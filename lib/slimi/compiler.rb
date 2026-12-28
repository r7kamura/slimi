# frozen_string_literal: true

require 'slimi'

module Slimi
  class Compiler
    PARSER_OPTIONS = %i[attr_list_delims code_attr_delims default_tag file filename implicit_text shortcut smart_text splat_prefix tabsize].freeze
    SUPPORTED_OPTION_NAMES = (PARSER_OPTIONS + %i[
      asciidoc
      attr_quote
      autoclose
      buffer
      coffee
      compiled_path
      css
      default_fixed_locals
      dictionary
      dictionary_access
      disable_capture
      disable_engines
      disable_escape
      enable_engines
      extract_fixed_locals
      fixed_locals
      format
      hyphen_underscore_attrs
      include_dirs
      indent
      indent_tags
      javascript
      js_wrapper
      logic_less
      markdown
      merge_attrs
      mime_type
      outvar
      postamble
      pre_tags
      preamble
      pretty
      rails
      rdoc
      ruby
      sass
      save_buffer
      scope_class
      scss
      smart_text_begin_chars
      smart_text_end_chars
      smart_text_escaping
      sort_attrs
      source_map
      streaming
      textile
      tr
      tr_fn
      tr_mode
      use_html_safe
      xml
    ]).freeze
    VOID_ELEMENTS = %w[area base br col embed hr img input keygen link menuitem meta param source track wbr].freeze

    def initialize(options = {})
      warn_unknown_options(options)
      @options = options
      @smart_text = SmartText.new(options) if options[:smart_text]
    end

    def call(source, sort_attrs: @options.fetch(:sort_attrs, true))
      raise ::ArgumentError, 'Expected template source' unless source.is_a?(::String)

      @format = html_format
      result = Slimi.parse(source, **@options.slice(*PARSER_OPTIONS))
      raise TemplateError, result.errors.first unless result.success?

      @sort_attrs = sort_attrs
      compile_document(result.document, source)
    end

    private

    def warn_unknown_options(options)
      unknown = options.keys - SUPPORTED_OPTION_NAMES
      return if unknown.empty?

      warn "Slimi: ignoring unknown options: #{unknown.sort_by(&:to_s).map(&:inspect).join(', ')}"
    end

    def compile_document(document, source)
      @attributes = @control = @markup = nil
      @generator = Generator.new(@options.merge(format: @format, xml: @options[:format] == :xml))
      @partials = Partial.new(@options).resolve(document) if @options[:include_dirs]
      sources = [source]
      @partials&.each_value { |partial| sources << partial.location.source.text }
      @generator.generate(sources) do
        initialize_dictionary if @options[:logic_less]
        visit_body(document.body)
      end
    end

    def html_format
      format = @options.fetch(:format, :xhtml)
      format = :html if %i[html4 html5].include?(format)
      format = :xhtml if format == :xml
      raise ::ArgumentError, "Invalid format #{format.inspect}" unless MarkupCompiler::DOCTYPES.key?(format)

      format
    end

    def initialize_dictionary
      access = ::Kernel.Array(@options.fetch(:dictionary_access, Dictionary::ACCESS)).flatten.compact
      raise ::ArgumentError, 'Invalid dictionary access' if access.empty? || !(access - Dictionary::ACCESS).empty?

      @dictionary = @generator.dictionary_name
      @generator.ruby("#{@dictionary} = ::Slimi::Dictionary.new(#{@options.fetch(:dictionary, 'self')}, #{access.inspect})")
    end

    def expression_for(node)
      @generator.source_node = node if @options[:source_map] || @options[:rails]
      source = node.ruby_source
      return source unless @options[:logic_less] && source != 'yield'
      return "#{@dictionary}.to_s" if source == 'self'

      "#{@dictionary}.lookup(#{source.to_sym.inspect})"
    end

    def visit_body(nodes)
      nodes = nodes.grep_v(SlimCommentNode)
      index = 0
      while index < nodes.size
        node = nodes[index]
        if node.is_a?(ControlNode)
          index = control.visit_control(nodes, index)
        elsif node.is_a?(OutputNode)
          with_spaces(whitespace_markers(node)) do
            index = visit_output(nodes, index)
          end
        elsif @smart_text && (node.is_a?(TextNode) || node.is_a?(InterpolatedTextNode))
          @smart_text.surround(nodes, index, @generator) { visit(node) }
          index += 1
        else
          visit(node)
          index += 1
        end
      end
    end

    def visit(node)
      case node
      when DoctypeNode, EmbeddedNode, HtmlCommentNode then visit_markup(node)
      when TagNode then visit_tag(node)
      when InterpolatedTextNode, TextNode then visit_text(node)
      when InterpolationNode
        node.escape? ? @generator.escaped(expression_for(node)) : @generator.raw(expression_for(node))
      else raise UnsupportedFeatureError.new(node, node.class.name)
      end
    end

    def visit_output(nodes, index)
      control.visit_output(nodes, index)
    end

    def visit_markup(node)
      markup.call(node)
    end

    def visit_tag(node)
      return visit_body(@partials.fetch(node).body) if @partials && node.name == 'include'

      with_spaces(whitespace_markers(node) + whitespace_markers(inline_output(node))) { render_tag(node) }
    end

    def whitespace_markers(node)
      node&.whitespace_control_location&.slice.to_s
    end

    def render_tag(node)
      if node.implicit? && node.attributes.first.is_a?(SplatNode)
        visit_dynamic_tag(node)
      else
        @generator.before_tag(node.name)
        @generator.text("<#{node.name}")
        attributes.call(node.attributes) unless node.attributes.empty?
        visit_tag_body(node) { @generator.text("</#{node.name}>") }
      end
    end

    def visit_dynamic_tag(node)
      @generator.before_tag(nil)
      name = @generator.open_dynamic_tag(node.name, sort_attrs: @sort_attrs) do
        node.attributes.each { |attribute| attributes.visit_splat_attribute(attribute) }
      end
      visit_tag_body(node, nil) { @generator.close_dynamic_tag(name) }
      @generator.ruby('end')
    end

    def visit_tag_body(node, name = node.name)
      if node.self_closing? || (name && node.body.all?(SlimCommentNode) && autoclose?(name))
        @generator.text(@format == :html ? '>' : ' />')
        return
      end

      @generator.text('>')
      @generator.enter_tag(name)
      if inline_output(node)
        visit_output(node.body, 0)
      else
        visit_body(node.body)
      end
      @generator.leave_tag(name, empty: node.body.all?(SlimCommentNode))
      yield
    end

    def autoclose?(name)
      (@options[:format] == :xml && !@options[:pretty]) || @options.fetch(:autoclose, VOID_ELEMENTS).include?(name)
    end

    def with_spaces(markers)
      @generator.content(' ') if markers.include?('<')
      yield
      @generator.content(' ') if markers.include?('>')
    end

    def inline_output(node)
      first = node.body.first
      first if first.is_a?(OutputNode) && first.location.start_line == node.location.end_line
    end

    def visit_text(node)
      markers = text_markers(node)
      with_spaces(node.operator == "'" ? "#{markers}>" : markers) do
        render_text(node, markers)
      end
    end

    def text_markers(node)
      return '' unless node.operator_location&.end_byte_offset == node.content_location.start_byte_offset

      node.content_location.slice[/\A[<>]{1,2}(?= |\r|$)/].to_s
    end

    def render_text(node, markers)
      indent = TextIndent.new(node, markers, @options.fetch(:tabsize, 4))
      parts = node.is_a?(InterpolatedTextNode) ? node.body : [node]
      translation = Translation.new(@options, @generator) if @options[:tr]
      parts.each do |part|
        if part.is_a?(InterpolationNode)
          translation ? translation.interpolate(expression_for(part), part.escape?) : visit(part)
        else
          text = indent.normalize(part.content_location.slice).gsub('\#{', '#{')
          text = @smart_text.escape(node, text) if @smart_text
          translation ? translation.text(text) : @generator.content(text)
        end
      end
      translation&.emit
    end

    def attributes
      @attributes ||= AttributeCompiler.new(@generator, @options, sort_attrs: @sort_attrs, expression: method(:expression_for))
    end

    def control
      @control ||= ControlCompiler.new(@generator, @options, dictionary: @dictionary, expression: method(:expression_for), &method(:visit_body))
    end

    def markup
      @markup ||= MarkupCompiler.new(@generator, @options, format: @format, attributes:, expression: method(:expression_for), &method(:visit_body))
    end
  end
end
