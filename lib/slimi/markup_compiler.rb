# frozen_string_literal: true

require 'slimi'

module Slimi
  class MarkupCompiler
    DOCTYPES = {
      html: {
        '5' => '<!DOCTYPE html>',
        'frameset' => '<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01 Frameset//EN" "http://www.w3.org/TR/html4/frameset.dtd">',
        'html' => '<!DOCTYPE html>',
        'strict' => '<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01//EN" "http://www.w3.org/TR/html4/strict.dtd">',
        'transitional' => '<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01 Transitional//EN" "http://www.w3.org/TR/html4/loose.dtd">'
      }.freeze,
      xhtml: {
        '1.1' => '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.1//EN" "http://www.w3.org/TR/xhtml11/DTD/xhtml11.dtd">',
        '5' => '<!DOCTYPE html>',
        'basic' => '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML Basic 1.1//EN" "http://www.w3.org/TR/xhtml-basic/xhtml-basic11.dtd">',
        'frameset' => '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Frameset//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-frameset.dtd">',
        'html' => '<!DOCTYPE html>',
        'mobile' => '<!DOCTYPE html PUBLIC "-//WAPFORUM//DTD XHTML Mobile 1.2//EN" "http://www.openmobilealliance.org/tech/DTD/xhtml-mobile12.dtd">',
        'strict' => '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Strict//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-strict.dtd">',
        'svg' => '<!DOCTYPE svg PUBLIC "-//W3C//DTD SVG 1.1//EN" "http://www.w3.org/Graphics/SVG/1.1/DTD/svg11.dtd">',
        'transitional' => '<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Transitional//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-transitional.dtd">'
      }.freeze
    }.freeze
    EMBEDDED_WRAPPERS = {
      'coffee' => 'script',
      'css' => 'style',
      'javascript' => 'script',
      'sass' => 'style',
      'scss' => 'style'
    }.freeze
    JAVASCRIPT_WRAPPERS = {
      both: ["<!--\n//<![CDATA[\n", "\n//]]>\n//-->"],
      cdata: ["\n//<![CDATA[\n", "\n//]]>\n"],
      comment: ["<!--\n", "\n//-->"]
    }.freeze

    def initialize(generator, options, format:, attributes:, expression:, &body)
      @generator = generator
      @options = options
      @format = format
      @attributes = attributes
      @expression = expression
      @body = body
    end

    def call(node)
      case node
      when DoctypeNode then visit_doctype(node)
      when EmbeddedNode then visit_embedded(node)
      when HtmlCommentNode then visit_html_comment(node)
      else raise UnsupportedFeatureError.new(node, node.class.name)
      end
    end

    private

    def visit_doctype(node)
      @generator.before_tag('doctype')
      @generator.text(doctype_declaration(node.type.to_s, @format))
    end

    def doctype_declaration(type, format)
      return xml_declaration(type, format) if type.match?(/\Axml(?:\s|\z)/)

      DOCTYPES.fetch(format).fetch(type) { raise ::ArgumentError, "Invalid doctype #{type}" }
    end

    def xml_declaration(type, format)
      raise ::ArgumentError, 'Invalid xml directive in html mode' if format == :html

      encoding = type[/\Axml\s+(.+)\z/, 1] || 'utf-8'
      quote = @options.fetch(:attr_quote, '"')
      "<?xml version=#{quote}1.0#{quote} encoding=#{quote}#{encoding}#{quote} ?>"
    end

    def visit_html_comment(node)
      @generator.before_tag('comment')
      if node.condition
        visit_conditional_comment(node)
      else
        visit_verbatim_comment(node)
      end
    end

    def visit_conditional_comment(node)
      @generator.text("<!--[#{node.condition}]>")
      @body.call(node.body)
      @generator.before_tag('comment')
      @generator.text('<![endif]-->')
    end

    def visit_verbatim_comment(node)
      @generator.text('<!--')
      visit_verbatim_text(node.body.first, inline: inline_comment_body?(node)) unless node.body.first.content_location.slice.empty?
      @generator.text('-->')
    end

    def inline_comment_body?(node)
      node.body.first.content_location.start_line == node.location.start_line
    end

    def visit_embedded(node)
      ensure_engine_enabled(node)
      case node.name
      when *EMBEDDED_WRAPPERS.keys then visit_wrapped_embedded(node)
      when 'ruby' then visit_embedded_ruby(node)
      else visit_document_engine(node)
      end
    end

    def ensure_engine_enabled(node)
      name = node.name.to_sym
      enabled = engine_list(@options[:enable_engines])
      disabled = engine_list(@options[:disable_engines])
      return if (!enabled || enabled.include?(name)) && (!disabled || !disabled.include?(name))

      raise Errors::CompileError, "Embedded engine #{name} is disabled"
    end

    def engine_list(list)
      return unless list
      raise ::ArgumentError, 'Option :enable_engines/:disable_engines must be String or Symbol list' unless list.is_a?(::Array)

      list.map(&:to_sym)
    end

    def visit_wrapped_embedded(node)
      tag = EMBEDDED_WRAPPERS.fetch(node.name)
      @generator.before_tag(tag)
      @generator.text("<#{tag}")
      @attributes.call(node.attributes)
      @generator.text('>')
      @generator.enter_tag(tag)
      wrapper = javascript_wrapper if node.name == 'javascript'
      @generator.content(wrapper.first) if wrapper
      if %w[css javascript].include?(node.name)
        visit_verbatim_text(node.body.first, inline: inline_embedded_body?(node))
      else
        text = normalized_verbatim(node.body.first, inline: inline_embedded_body?(node))
        @generator.content(EmbeddedRenderer.new(node.name, @options).render(text))
      end
      @generator.content(wrapper.last) if wrapper
      @generator.leave_tag(tag)
      @generator.text("</#{tag}>")
    end

    def inline_embedded_body?(node)
      node.body.first.content_location.start_line == node.location.start_line
    end

    def javascript_wrapper
      wrapper = @options[:js_wrapper]
      wrapper = @format == :xhtml ? :cdata : :comment if wrapper == :guess
      return if wrapper.nil?
      return wrapper if wrapper.is_a?(::Array) && wrapper.size == 2

      JAVASCRIPT_WRAPPERS.fetch(wrapper) { raise ::ArgumentError, "Invalid JavaScript wrapper #{wrapper.inspect}" }
    end

    def visit_embedded_ruby(node)
      raise Errors::CompileError, 'Embedded code is forbidden in logic less mode' if @options[:logic_less]

      source = normalized_verbatim(node.body.first, inline: inline_embedded_body?(node))
      return if source.empty?

      @generator.source_node = node
      @generator.ruby(source)
    end

    def visit_document_engine(node)
      body = node.body.first
      inline = inline_embedded_body?(node)
      return visit_interpolated_markdown(body, inline:) if node.name == 'markdown' && body.is_a?(InterpolatedTextNode)

      visit_verbatim_text(body, inline:) do |text|
        EmbeddedRenderer.new(node.name, @options).render(text)
      end
    end

    def visit_interpolated_markdown(node, inline:)
      buffer = @generator.markdown_buffer
      @generator.ruby("#{buffer} = +''")
      markdown_lines(node, inline:).each_with_index do |line, index|
        @generator.ruby("#{buffer} << \"\\n\"") unless index.zero?
        line.each do |part|
          @generator.ruby("#{buffer} << #{markdown_expression(part)}") unless part == ''
        end
      end
      settings = MarkdownOptions.new.call(@options[:markdown] || {})
      @generator.raw("::Slimi::EmbeddedRenderer.new(:markdown, {markdown: #{settings}}).render(#{buffer})")
    end

    def markdown_expression(part)
      return part.gsub('\#{', '#{').dump if part.is_a?(::String)

      @generator.interpolation_expression(@expression.call(part), part.escape?)
    end

    def markdown_lines(node, inline:)
      lines = [[]]
      node.body.each do |part|
        if part.is_a?(InterpolationNode)
          lines.last << '' if lines.last.empty?
          lines.last << part
        else
          first, *rest = part.location.slice.split(/\r\n?|\n/, -1)
          lines.last << first if first
          rest.each { |text| lines << [text] }
        end
      end
      normalize_markdown_lines(lines, inline:)
    end

    def normalize_markdown_lines(lines, inline:)
      lines.each { |line| line.replace(['']) if line.one? && line.first.is_a?(::String) && line.first.strip.empty? }
      first = lines.shift if inline
      lines.shift while !inline && lines.first == ['']
      lines.pop while !inline && lines.last == ['']
      base = nil
      lines.each do |line|
        next if line == ['']

        width = indent_width(line.first)
        base ||= width
        line[0] = (' ' * [width - base, 0].max) + line.first.sub(/\A[ \t]+/, '')
      end
      first ? lines.unshift(first) : lines
    end

    def visit_verbatim_text(node, inline:)
      expressions = []
      marker = interpolation_marker(node.content_location.slice, converted: block_given?) if node.is_a?(InterpolatedTextNode)
      text = verbatim_text(node, marker, expressions)
      text = normalize_content(text, inline:).gsub('\#{', '#{')
      text = yield text if block_given?
      verbatim_fragments(text, marker, expressions.size).each_slice(2) do |fragment, index|
        @generator.content(fragment) if block_given? || !fragment.empty?
        emit_verbatim_interpolation(expressions.fetch(index.to_i - 1)) if index
      end
    end

    def verbatim_fragments(text, marker, count)
      return [text] if count.zero?

      fragments = text.split(/#{marker}(\d+)%/)
      numbers = fragments.each_slice(2).filter_map { |_, number| number }
      return fragments if numbers == (1..count).map(&:to_s)

      raise Errors::CompileError, 'Embedded converter did not preserve interpolation markers'
    end

    def interpolation_marker(text, converted:)
      if converted
        require 'digest/sha2'

        return "slimi#{::Digest::SHA256.hexdigest(text)}x"
      end

      index = 0
      index += 1 while text.include?("%slimi#{index}%")
      "%slimi#{index}%"
    end

    def verbatim_text(node, marker, expressions)
      return node.content_location.slice unless node.is_a?(InterpolatedTextNode)

      node.body.map do |part|
        next part.location.slice unless part.is_a?(InterpolationNode)

        expressions << part
        "#{marker}#{expressions.size}%"
      end.join
    end

    def emit_verbatim_interpolation(node)
      if node.escape?
        @generator.escaped(@expression.call(node))
      else
        @generator.raw(@expression.call(node))
      end
    end

    def normalized_verbatim(node, inline:)
      normalize_content(node.content_location.slice, inline:)
    end

    def normalize_content(text, inline:)
      content = text.gsub("\r\n", "\n").tr("\r", "\n")
      lines = content.split("\n", -1)
      if inline && !content.start_with?("\n")
        join_inline_verbatim(lines.shift.to_s, lines)
      else
        normalize_nested_lines(lines)
      end
    end

    def join_inline_verbatim(first, lines)
      rest = normalize_nested_lines(lines, trim: false)
      rest.empty? ? first : "#{first}\n#{rest}"
    end

    def normalize_nested_lines(lines, trim: true)
      lines = trim_blank_lines(lines) if trim
      return '' if lines.empty?

      base = nil
      lines.map { |line| normalize_nested_line(line, base) { |width| base ||= width } }.join("\n")
    end

    def trim_blank_lines(lines)
      lines.drop_while { |line| line.strip.empty? }.reverse.drop_while { |line| line.strip.empty? }.reverse
    end

    def normalize_nested_line(line, base)
      return '' if line.strip.empty?

      width = indent_width(line)
      yield width
      (' ' * [width - (base || width), 0].max) + line.sub(/\A[ \t]+/, '')
    end

    def indent_width(line)
      line[/\A[ \t]*/].chars.sum { |char| char == "\t" ? 4 : 1 }
    end
  end
end
