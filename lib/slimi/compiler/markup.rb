# frozen_string_literal: true

require 'slimi/embedded_renderer'
require 'temple'

module Slimi
  class Compiler
    module Markup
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

      private

      def visible_nodes(nodes)
        nodes.reject { |node| node.is_a?(SlimCommentNode) }
      end

      def visit_markup(node)
        case node
        when DoctypeNode then visit_doctype(node)
        when EmbeddedNode then visit_embedded(node)
        when HtmlCommentNode then visit_html_comment(node)
        else unsupported(node, node.class.name)
        end
      end

      def visit_doctype(node)
        @generator.before_tag('doctype')
        @generator.text(doctype_declaration(node.type.to_s, html_format))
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

      def html_format
        format = @options.fetch(:format, :xhtml)
        format = format.to_sym if format.is_a?(::String)
        format = :html if %i[html4 html5].include?(format)
        format = :xhtml if format == :xml
        raise ::ArgumentError, "Invalid format #{format.inspect}" unless DOCTYPES.key?(format)

        format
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
        visit_body(node.body)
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
        settings = Embedded.settings(@options)
        enabled = engine_list(settings[:enable_engines])
        disabled = engine_list(settings[:disable_engines])
        return if (!enabled || enabled.include?(name)) && (!disabled || !disabled.include?(name))

        raise ::Temple::FilterError, "Embedded engine #{name} is disabled"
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
        visit_attributes(node.attributes)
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
        wrapper = html_format == :xhtml ? :cdata : :comment if wrapper == :guess
        return if wrapper.nil?
        return wrapper if wrapper.is_a?(::Array) && wrapper.size == 2

        JAVASCRIPT_WRAPPERS.fetch(wrapper) { raise ::ArgumentError, "Invalid JavaScript wrapper #{wrapper.inspect}" }
      end

      def visit_embedded_ruby(node)
        raise ::Temple::FilterError, 'Embedded code is forbidden in logic less mode' if @options[:logic_less]

        source = normalized_verbatim(node.body.first, inline: inline_embedded_body?(node))
        return if source.empty?

        @generator.source_location = node.body.first.content_location
        @generator.ruby(source)
      end

      def visit_document_engine(node)
        body = node.body.first
        marker = "%#{body.object_id.to_s(36)}%"
        expressions = []
        text = if body.is_a?(InterpolatedTextNode)
                 body.body.map do |part|
                   next part.location.slice unless part.is_a?(InterpolationNode)

                   expressions << part
                   "#{marker}#{expressions.size}%"
                 end.join
               else
                 body.content_location.slice
               end
        text = normalize_content(text, inline: inline_embedded_body?(node))
        html = EmbeddedRenderer.new(node.name, @options).render(text.gsub('\#{', '#{'))
        html.split(/#{marker}(\d+)%/).each_slice(2) do |fragment, index|
          @generator.content(fragment)
          emit_verbatim_interpolation(expressions.fetch(index.to_i - 1)) if index
        end
      end

      def visit_verbatim_text(node, inline:)
        emit_verbatim_fragments(normalized_verbatim(node, inline:), interpolation_nodes(node))
      end

      def interpolation_nodes(node)
        return [] unless node.is_a?(InterpolatedTextNode)

        node.body.grep(InterpolationNode)
      end

      def emit_verbatim_fragments(text, interpolations)
        index = 0
        remainder = text
        until remainder.empty?
          if remainder.start_with?('#{')
            emit_verbatim_interpolation(interpolations.fetch(index))
            remainder = remainder.byteslice(interpolation_span(remainder), remainder.bytesize)
            index += 1
          else
            fragment = remainder[/\A(?:\\#\{|\\.|[^#\\]|#(?!\{))+/m] || remainder.byteslice(0, 1)
            @generator.content(fragment.gsub('\#{', '#{'))
            remainder = remainder.byteslice(fragment.bytesize, remainder.bytesize)
          end
        end
      end

      def emit_verbatim_interpolation(node)
        if node.escape?
          @generator.escaped(expression_for(node))
        else
          @generator.raw(expression_for(node))
        end
      end

      def interpolation_span(text)
        depth = 0
        text.each_char.with_index do |char, index|
          depth += 1 if char == '{'
          depth -= 1 if char == '}'
          return index + 1 if depth.zero? && index.positive?
        end
        text.bytesize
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
end
