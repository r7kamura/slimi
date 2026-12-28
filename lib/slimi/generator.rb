# frozen_string_literal: true

require 'cgi/escape'
require 'slimi/pretty_printer'

module Slimi
  class Generator
    Pretty = PrettyPrinter

    MERGE_ATTRS = { 'class' => ' ' }.freeze

    class Attributes
      def initialize(attr_quote: '"', html: false, hyphen_underscore_attrs: false, merge_attrs: MERGE_ATTRS, use_html_safe: false)
        @attr_quote = attr_quote
        @html = html
        @hyphen_underscore_attrs = hyphen_underscore_attrs
        @use_html_safe = use_html_safe
        @merge_attrs = merge_attrs
        @attributes = {}
      end

      def add(name, value, escape:)
        if %w[aria data].include?(name) && value.is_a?(::Hash)
          expand(name, value, escape)
        else
          store(name, value, escape)
        end
      end

      def render(sort_attrs:)
        sort_attrs ? @attributes.sort.map(&:last).join : @attributes.values.join
      end

      private

      def expand(name, value, escape)
        if value.is_a?(::Hash)
          value.each do |key, child|
            key = key.to_s.tr('_', '-') if @hyphen_underscore_attrs
            expand("#{name}-#{key}", child, escape)
          end
        else
          store(name, value.equal?(true) ? true : value.to_s, escape)
        end
      end

      def store(name, value, escape)
        rendered = Generator.attribute(name, value, attr_quote: @attr_quote, escape:, html: @html, merge_attrs: @merge_attrs, use_html_safe: @use_html_safe)
        return if rendered.empty?

        raise Errors::InvalidAttributeNameError, "Invalid attribute name '#{name}' was rendered" if %r{[\s\0"'>/=]}.match?(name)
        raise Errors::MultipleAttributesError, "Multiple #{name} attributes specified" if @attributes.key?(name)

        @attributes[name] = rendered
      end
    end

    def self.escape(value, use_html_safe)
      text = value.to_s
      return text if use_html_safe && (html_safe?(text) || html_safe?(value))

      ::CGI.escapeHTML(text)
    end

    def self.html_safe?(value)
      value.respond_to?(:html_safe?) && value.html_safe?
    end

    def self.attribute(name, value, attr_quote: '"', escape: true, html: false, merge_attrs: MERGE_ATTRS, use_html_safe: false)
      if merge_attrs[name]
        value = value.to_s
        return '' if value.empty?
      else
        return '' unless value
        return " #{name}" if html && value.equal?(true)

        value = '' if value.equal?(true)
      end
      %( #{name}=#{attr_quote}#{escape ? escape(value, use_html_safe) : value}#{attr_quote})
    end

    def self.merged_value(values, separator)
      return values.first.to_s if values.one? && !values.first.is_a?(::Array)

      values.flatten.map(&:to_s).reject(&:empty?).join(separator)
    end

    class SplatAttributes
      HYPHEN_NAMES = %w[aria data].freeze
      INVALID_ATTRIBUTE_NAME_REGEXP = %r{[\s\0"'>/=]}

      def initialize(attr_quote: '"', html: false, hyphen_underscore_attrs: false, merge_attrs: MERGE_ATTRS, use_html_safe: false)
        @attr_quote = attr_quote
        @html = html
        @hyphen_underscore_attrs = hyphen_underscore_attrs
        @use_html_safe = use_html_safe
        @merge_attrs = merge_attrs
        @attributes = {}
      end

      def static(name, value)
        store(name, value)
      end

      def code(name, escape, value)
        if (separator = @merge_attrs[name])
          merge_attribute(name, escape, value, separator)
        elsif HYPHEN_NAMES.include?(name) && value.is_a?(::Hash)
          hyphen(name, escape, value)
        elsif value != false && !value.nil?
          store(name, rendered_code_value(escape, value))
        end
      end

      def splat(value)
        value.each { |name, child| code(name.to_s, true, child) }
      end

      def render(sort_attrs:)
        attributes = sort_attrs ? @attributes.sort : @attributes
        attributes.map { |name, value| render_attribute(name, value) }.join
      end

      private

      def merge_attribute(name, escape, value, separator)
        value = value.is_a?(::Array) ? value.join(separator) : value.to_s
        store(name, escape_html(escape, value)) unless value.empty?
      end

      def hyphen(name, escape, value)
        if value.is_a?(::Hash)
          value.each do |key, child|
            key = key.to_s.tr('_', '-') if @hyphen_underscore_attrs
            hyphen("#{name}-#{key}", escape, child)
          end
        else
          store(name, rendered_hyphen_value(escape, value))
        end
      end

      def rendered_code_value(escape, value)
        value.equal?(true) ? true : escape_html(escape, value.to_s)
      end

      def rendered_hyphen_value(escape, value)
        value.equal?(true) ? true : escape_html(escape, value)
      end

      def store(name, value)
        raise Errors::InvalidAttributeNameError, "Invalid attribute name '#{name}' was rendered" if INVALID_ATTRIBUTE_NAME_REGEXP.match?(name)

        if @attributes.key?(name)
          raise "Multiple #{name} attributes specified" unless @merge_attrs[name]

          @attributes[name] = "#{@attributes[name]}#{@merge_attrs[name]}#{value}"
        else
          @attributes[name] = value
        end
      end

      def render_attribute(name, value)
        return " #{name}" if @html && value.equal?(true)

        %( #{name}=#{@attr_quote}#{value.equal?(true) ? '' : value}#{@attr_quote})
      end

      def escape_html(escape, value)
        escape ? Generator.escape(value, @use_html_safe) : value.to_s
      end
    end

    def initialize(options = {})
      @options = options
      @merge_attrs = options.fetch(:merge_attrs, MERGE_ATTRS)
      @attr_quote = options.fetch(:attr_quote, '"').to_s
      @pretty = PrettyPrinter.new(options) if options[:pretty]
      @html = options[:format] == :html
      @use_html_safe = options.fetch(:use_html_safe, false) == true
      @source = +''
      @pending_text = +''
      @tag_index = 0
    end

    class DynamicTagAttributes < SplatAttributes
      def with_tag_name(default_tag)
        tag = @attributes.delete('tag').to_s
        yield(tag.empty? ? default_tag : tag)
      end
    end

    def open_dynamic_tag(default_tag, sort_attrs:)
      @tag_index += 1
      name = "#{@prefix}tag_#{@tag_index}"
      ruby("#{@attributes_name} = ::Slimi::Generator::DynamicTagAttributes.new(#{collection_options})")
      yield
      ruby("#{@attributes_name}.with_tag_name(#{default_tag.dump}) do |#{name}|")
      append("+'<' << #{name} << #{@attributes_name}.render(sort_attrs: #{sort_attrs ? 'true' : 'false'})")
      name
    end

    def close_dynamic_tag(name)
      append("+'</' << #{name} << '>'")
    end

    def generate(template)
      @buffer_name = @options[:outvar] || @options[:buffer]
      @prefix = unused_prefix(template, @buffer_name.to_s)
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
      if @source_node && @options[:source_map]
        @options[:source_map][@source.bytesize] = @source_node
        @source_node = nil
      end
      @source << source << "\n"
    end

    def append(expression)
      ruby(append_source(expression))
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
      if @use_html_safe
        append("::Slimi::Generator.escape((#{expression}\n), true)")
      else
        append("::CGI.escapeHTML((#{expression}\n).to_s)")
      end
    end

    def output_block(source, offset, &)
      result = "#{@prefix}result_#{offset}"
      ruby("#{result} = #{source}")
      if @options[:disable_capture]
        yield
      else
        capture(offset, &)
      end
      ruby('end')
      result
    end

    def collect_attributes(expand:, sort_attrs:)
      @collecting_attributes = true
      ruby("#{@attributes_name} = ::Slimi::Generator::Attributes.new(#{collection_options(expand:)})")
      yield
      append("#{@attributes_name}.render(sort_attrs: #{sort_attrs ? 'true' : 'false'})")
      @collecting_attributes = false
    end

    def literal_attribute(name, value, escape: true)
      value = escaped_static_value(value, escape) unless value.equal?(true)
      return dynamic_attribute(name, value.inspect, escape: false) if @collecting_attributes

      text(Generator.attribute(name, value, attr_quote: @attr_quote, escape: false, html: @html, merge_attrs: @merge_attrs))
    end

    def string_expression(expression, escape)
      value = "(#{expression}\n).to_s"
      return value unless escape?(escape)

      @use_html_safe ? "::Slimi::Generator.escape(#{value}, true).to_str" : "::CGI.escapeHTML(#{value})"
    end

    def merged_expression(expression, escape, separator)
      string_expression("::Slimi::Generator.merged_value([#{expression}\n], #{separator.dump})", escape)
    end

    def dynamic_attribute(name, expression, escape: true)
      escape = false if @options[:disable_escape]
      return write_attribute(name, expression, escape) unless @collecting_attributes || @merge_attrs[name] || @options[:rails]

      arguments = "#{name.dump}, (#{expression}\n), escape: #{escape}"
      return ruby("#{@attributes_name}.add(#{arguments})") if @collecting_attributes

      append("::Slimi::Generator.attribute(#{arguments}, #{attribute_options})")
    end

    def splat_interpolated_attribute(name, expression)
      ruby("#{@attributes_name}.static(#{name.dump}, #{expression})")
    end

    def collect_splat_attributes(sort_attrs:)
      ruby("#{@attributes_name} = ::Slimi::Generator::SplatAttributes.new(#{collection_options})")
      yield
      append("#{@attributes_name}.render(sort_attrs: #{sort_attrs ? 'true' : 'false'})")
    end

    def splat_static_attribute(name, value, escape: true)
      ruby("#{@attributes_name}.static(#{name.dump}, #{escaped_static_value(value, escape).dump})")
    end

    def splat_code_attribute(name, escape, expression)
      ruby("#{@attributes_name}.code(#{name.dump}, #{escape?(escape) ? 'true' : 'false'}, (#{expression}\n))")
    end

    def splat_attributes(expression)
      ruby("#{@attributes_name}.splat((#{expression}\n))")
    end

    def escaped_static_value(value, escape)
      escape?(escape) ? Generator.escape(value, @use_html_safe) : value
    end

    def raw(expression)
      expression = @pretty.expression(expression) if @pretty
      append("(#{expression}\n).to_s")
    end

    private

    def escape?(enabled)
      enabled && !@options[:disable_escape]
    end

    def append_source(expression)
      if @options[:rails]
        "#{@buffer_name}.safe_concat(#{expression})"
      else
        "#{@buffer_name} << #{expression}"
      end
    end

    def flush_buffer
      if @initialize_buffer
        @source << "#{@buffer_name} = #{initial_buffer}\n"
        @initialize_buffer = false
      end
      return if @pending_text.empty?

      @source << append_source("#{@pending_text.dump}.freeze") << "\n"
      @pending_text.clear
    end

    def write_attribute(name, expression, escape)
      value = "#{@prefix}value"
      ruby("#{value} = (#{expression}\n)")
      ruby("if #{value}")
      ruby("if #{value}.equal?(true)")
      text(Generator.attribute(name, true, html: @html))
      ruby('else')
      text(%( #{name}="))
      escape ? escaped(value) : raw(value)
      text('"')
      ruby('end')
      ruby('end')
    end

    def capture(offset, &)
      outer = @buffer_name
      @buffer_name = "#{@prefix}capture_#{offset}"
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

    def initial_buffer
      unless @options[:rails]
        literal = @pending_text.dump
        @pending_text.clear
        return "#{literal}.dup"
      end

      @options[:streaming] ? 'output_buffer || ::ActionView::OutputBuffer.new' : '::ActionView::OutputBuffer.new'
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

    def unused_prefix(template, buffer_name)
      prefix = '_slimi_'
      index = 0
      while template.include?(prefix) || buffer_name.include?(prefix)
        index += 1
        prefix = "_slimi#{index}_"
      end
      prefix
    end
  end
end
