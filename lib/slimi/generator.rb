# frozen_string_literal: true

require 'ripper'
require 'slimi'

module Slimi
  class Generator
    MERGE_ATTRS = AttributeRenderer::MERGE_ATTRS

    def initialize(options = {})
      @options = options
      @output = options[:rails] ? RailsOutput : StringOutput
      @merge_attrs = options.fetch(:merge_attrs, MERGE_ATTRS)
      @attr_quote = options.fetch(:attr_quote, '"').to_s
      @pretty = PrettyPrinter.new(options) if options[:pretty]
      @html = options[:format] == :html
      @use_html_safe = options.fetch(:use_html_safe, false) == true
      @source = +''
      @generated_line = 1 if options[:rails]
      @pending_text = +''
      @block_index = 0
      @tag_index = 0
    end

    def open_dynamic_tag(default_tag, sort_attrs:)
      @tag_index += 1
      name = "#{@prefix}tag_#{@tag_index}"
      ruby("#{@attributes_name} = ::Slimi::AttributeRenderer::DynamicTagAttributes.new(#{collection_options})")
      yield
      ruby("#{@attributes_name}.with_tag_name(#{default_tag.dump}) do |#{name}|")
      append("+'<' << #{name} << #{@attributes_name}.render(sort_attrs: #{sort_attrs ? 'true' : 'false'})")
      name
    end

    def close_dynamic_tag(name)
      append("+'</' << #{name} << '>'")
    end

    def generate(sources)
      @buffer_name = @options[:outvar] || @options[:buffer]
      @prefix = unused_prefix(sources, @buffer_name.to_s)
      @buffer_name ||= "#{@prefix}buffer"
      @attributes_name = "#{@prefix}attributes"
      save_buffer if save_buffer?
      generate_body do
        text(@options[:preamble]) if @options[:preamble]
        yield
        text(@options[:postamble]) if @options[:postamble]
      end
      restore_buffer if save_buffer?
      @source
    end

    def dictionary_name
      "#{@prefix}dictionary"
    end

    def generate_body
      @initialize_buffer = true
      yield
      ruby(@buffer_name)
    end

    attr_writer :source_node

    def ruby(source)
      flush_buffer
      align_source if @generated_line && @source_node
      @options[:source_map][@source.bytesize] = @source_node if @source_node && @options[:source_map]
      emit(source, @source_node)
      @source_node = nil
    end

    def append(expression)
      ruby(@output.append(@buffer_name, expression))
    end

    def text(value)
      @pending_text << value
    end

    def before_tag(name)
      text(@pretty.tag(name)) if @pretty
    end

    def enter_tag(name)
      @pretty&.enter(name)
    end

    def leave_tag(name, empty: false)
      return unless @pretty

      indent = @pretty.leave(name)
      text(indent) unless empty
    end

    def content(value)
      text(@pretty ? @pretty.text(value) : value)
    end

    def escaped(expression)
      return raw(expression) if @options[:disable_escape]

      expression = @pretty.expression(expression) if @pretty
      append(interpolation_expression(expression, true))
    end

    def markdown_buffer
      "#{@prefix}markdown"
    end

    def interpolation_expression(expression, escape)
      value = "(#{terminated_expression(expression)})"
      return "#{value}.to_s" unless escape?(escape)

      @use_html_safe ? "::Slimi::AttributeRenderer.escape(#{value}, true)" : "::CGI.escapeHTML(#{value}.to_s)"
    end

    def output_block(source, &)
      index = @block_index
      @block_index += 1
      result = "#{@prefix}result_#{index}"
      ruby("#{result} = #{source}")
      if @options[:disable_capture]
        yield
      else
        capture(index, &)
      end
      ruby('end')
      result
    end

    def collect_attributes(expand:, sort_attrs:)
      @collecting_attributes = true
      ruby("#{@attributes_name} = ::Slimi::AttributeRenderer.new(#{collection_options(expand:)})")
      yield
      append("#{@attributes_name}.render(sort_attrs: #{sort_attrs ? 'true' : 'false'})")
      @collecting_attributes = false
    end

    def literal_attribute(name, value, escape: true)
      value = escaped_static_value(value, escape) unless value.equal?(true)
      return dynamic_attribute(name, value.inspect, escape: false) if @collecting_attributes

      text(AttributeRenderer.attribute(name, value, attr_quote: @attr_quote, escape: false, html: @html, merge_attrs: @merge_attrs))
    end

    def string_expression(expression, escape)
      value = "(#{terminated_expression(expression)}).to_s"
      return value unless escape?(escape)

      @use_html_safe ? "::Slimi::AttributeRenderer.escape(#{value}, true).to_str" : "::CGI.escapeHTML(#{value})"
    end

    def merged_expression(expression, escape, separator)
      string_expression("::Slimi::AttributeRenderer.merged_value([#{terminated_expression(expression)}], #{separator.dump})", escape)
    end

    def dynamic_attribute(name, expression, escape: true)
      escape = false if @options[:disable_escape]
      return write_attribute(name, expression, escape) if @output.inline_attributes? && !@collecting_attributes && !@merge_attrs[name]

      arguments = "#{name.dump}, (#{terminated_expression(expression)}), escape: #{escape}"
      return ruby("#{@attributes_name}.add(#{arguments})") if @collecting_attributes

      append("::Slimi::AttributeRenderer.attribute(#{arguments}, #{attribute_options})")
    end

    def splat_interpolated_attribute(name, expression)
      ruby("#{@attributes_name}.static(#{name.dump}, #{expression})")
    end

    def collect_splat_attributes(sort_attrs:)
      ruby("#{@attributes_name} = ::Slimi::AttributeRenderer::SplatAttributes.new(#{collection_options})")
      yield
      append("#{@attributes_name}.render(sort_attrs: #{sort_attrs ? 'true' : 'false'})")
    end

    def splat_static_attribute(name, value, escape: true)
      ruby("#{@attributes_name}.static(#{name.dump}, #{escaped_static_value(value, escape).dump})")
    end

    def splat_code_attribute(name, escape, expression)
      ruby("#{@attributes_name}.code(#{name.dump}, #{escape?(escape) ? 'true' : 'false'}, (#{terminated_expression(expression)}))")
    end

    def splat_attributes(expression)
      ruby("#{@attributes_name}.splat((#{terminated_expression(expression)}))")
    end

    def escaped_static_value(value, escape)
      escape?(escape) ? AttributeRenderer.escape(value, @use_html_safe) : value
    end

    def raw(expression)
      expression = @pretty.expression(expression) if @pretty
      append("(#{terminated_expression(expression)}).to_s")
    end

    private

    def align_source
      node = @source_node.is_a?(EmbeddedNode) ? @source_node.body.first : @source_node
      line = node.content_location.start_line
      return if line <= @generated_line

      @source << ("\n" * (line - @generated_line))
      @generated_line = line
    end

    def emit(source, node = nil)
      return @source << source << "\n" unless @generated_line

      @source << source
      @generated_line += source.count("\n")
      if node && (node.is_a?(EmbeddedNode) || node.is_a?(ControlNode) || trailing_comment?(source))
        @source << "\n"
        @generated_line += 1
      else
        @source << ';'
      end
    end

    def terminated_expression(expression)
      return expression if @generated_line && !trailing_comment?(expression)

      "#{expression}\n"
    end

    def trailing_comment?(source)
      source.include?('#') && ::Ripper.lex(source).last&.at(1) == :on_comment
    end

    def escape?(enabled)
      enabled && !@options[:disable_escape]
    end

    def flush_buffer
      if @initialize_buffer
        emit("#{@buffer_name} = #{@output.initial_value(@pending_text, @options)}")
        @initialize_buffer = false
      end
      return if @pending_text.empty?

      emit(@output.append(@buffer_name, "#{@pending_text.dump}.freeze"))
      @pending_text.clear
    end

    def write_attribute(name, expression, escape)
      value = "#{@prefix}value"
      ruby("#{value} = (#{expression}\n)")
      ruby("if #{value}")
      ruby("if #{value}.equal?(true)")
      text(AttributeRenderer.attribute(name, true, html: @html))
      ruby('else')
      text(%( #{name}="))
      escape ? escaped(value) : raw(value)
      text('"')
      ruby('end')
      ruby('end')
    end

    def capture(index, &)
      outer = @buffer_name
      @buffer_name = "#{@prefix}capture_#{index}"
      generate_body(&)
    ensure
      @buffer_name = outer
    end

    def attribute_options(html: @html)
      arguments = "attr_quote: #{@attr_quote.dump}, html: #{html}, use_html_safe: #{@use_html_safe}"
      @merge_attrs.equal?(MERGE_ATTRS) ? arguments : "#{arguments}, merge_attrs: #{@merge_attrs.inspect}"
    end

    def collection_options(expand: true)
      arguments = attribute_options(html: @html || (expand && @options[:xml]))
      @options[:hyphen_underscore_attrs] ? "#{arguments}, hyphen_underscore_attrs: true" : arguments
    end

    def save_buffer?
      @options[:outvar] || @options[:save_buffer]
    end

    def save_buffer
      ruby("#{@prefix}previous = #{@buffer_name} if defined?(#{@buffer_name})")
      ruby('begin')
    end

    def restore_buffer
      ruby('ensure')
      ruby("#{@buffer_name} = #{@prefix}previous")
      ruby('end')
    end

    def unused_prefix(sources, buffer_name)
      prefix = '_slimi_'
      index = 0
      while buffer_name.include?(prefix) || sources.any? { |source| source.include?(prefix) }
        index += 1
        prefix = "_slimi#{index}_"
      end
      prefix
    end
  end
end
