# frozen_string_literal: true

require 'cgi/escape'

module Slimi
  class Generator
    class Attributes
      def initialize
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
          value.each { |key, child| expand("#{name}-#{key}", child, escape) }
        else
          store(name, value.equal?(true) ? true : value.to_s, escape)
        end
      end

      def store(name, value, escape)
        rendered = Generator.attribute(name, value, escape:)
        return if rendered.empty?

        raise Errors::InvalidAttributeNameError, "Invalid attribute name '#{name}' was rendered" if %r{[\s\0"'>/=]}.match?(name)
        raise Errors::MultipleAttributesError, "Multiple #{name} attributes specified" if @attributes.key?(name)

        @attributes[name] = rendered
      end
    end

    def self.attribute(name, value, escape: true)
      if name == 'class'
        value = value.to_s
        return '' if value.empty?
      else
        return '' unless value

        value = '' if value.equal?(true)
      end
      %( #{name}="#{escape ? ::CGI.escapeHTML(value.to_s) : value}")
    end

    def self.class_names(values)
      values.flatten.map(&:to_s).reject(&:empty?).join(' ')
    end

    class SplatAttributes
      HYPHEN_NAMES = %w[aria data].freeze
      INVALID_ATTRIBUTE_NAME_REGEXP = %r{[\s\0"'>/=]}

      def initialize
        @attributes = {}
      end

      def static(name, value)
        store(name, value)
      end

      def code(name, escape, value)
        if name == 'class'
          merge_class(escape, value)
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

      def merge_class(escape, value)
        value = value.is_a?(::Array) ? splat_class_names(value) : value.to_s
        store('class', escape_html(escape, value)) unless value.empty?
      end

      def splat_class_names(values)
        names = values.flatten.map(&:to_s)
        first = names.index { |name| !name.empty? }
        return '' unless first

        names[first..(names.rindex { |name| !name.empty? })].join(' ')
      end

      def hyphen(name, escape, value)
        if value.is_a?(::Hash)
          value.each { |key, child| hyphen("#{name}-#{key}", escape, child) }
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
          raise Errors::MultipleAttributesError, "Multiple #{name} attributes specified" unless name == 'class'

          @attributes[name] = "#{@attributes[name]} #{value}"
        else
          @attributes[name] = value
        end
      end

      def render_attribute(name, value)
        %( #{name}="#{value.equal?(true) ? '' : value}")
      end

      def escape_html(escape, value)
        escape ? ::CGI.escapeHTML(value.to_s) : value.to_s
      end
    end

    def initialize(options = {})
      @options = options
      @source = +''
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
      ruby("#{@attributes_name} = ::Slimi::Generator::DynamicTagAttributes.new")
      yield
      ruby("#{@attributes_name}.with_tag_name(#{default_tag.dump}) do |#{name}|")
      append("+'<' << #{name} << #{@attributes_name}.render(sort_attrs: #{sort_attrs ? 'true' : 'false'})")
      name
    end

    def close_dynamic_tag(name)
      append("+'</' << #{name} << '>'")
    end

    def generate(template, &)
      @prefix = unused_prefix(template)
      @buffer_name = "#{@prefix}buffer"
      @attributes_name = "#{@prefix}attributes"
      generate_body(&)
    end

    def generate_body
      ruby("#{@buffer_name} = +''")
      yield
      ruby(@buffer_name)
    end

    def ruby(source)
      @source << source << "\n"
    end

    def append(expression)
      ruby("#{@buffer_name} << #{expression}")
    end

    def text(value)
      append(value.dump)
    end

    def escaped(expression)
      append("::CGI.escapeHTML((#{expression}\n).to_s)")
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

    def collect_attributes(sort_attrs:)
      @collecting_attributes = true
      ruby("#{@attributes_name} = ::Slimi::Generator::Attributes.new")
      yield
      append("#{@attributes_name}.render(sort_attrs: #{sort_attrs ? 'true' : 'false'})")
      @collecting_attributes = false
    end

    def literal_attribute(name, value, escape: true)
      return dynamic_attribute(name, value.dump, escape:) if @collecting_attributes

      text(Generator.attribute(name, value, escape:))
    end

    def string_expression(expression, escape)
      value = "(#{expression}\n).to_s"
      escape ? "::CGI.escapeHTML(#{value})" : value
    end

    def class_expression(expression, escape)
      string_expression("::Slimi::Generator.class_names([#{expression}\n])", escape)
    end

    def class_attribute(expressions)
      dynamic_attribute('class', "[#{expressions.join(', ')}].reject(&:empty?).join(' ')", escape: false)
    end

    def dynamic_attribute(name, expression, escape: true)
      arguments = "#{name.dump}, (#{expression}\n), escape: #{escape}"
      return ruby("#{@attributes_name}.add(#{arguments})") if @collecting_attributes

      append("::Slimi::Generator.attribute(#{arguments})")
    end

    def splat_interpolated_attribute(name, expression)
      ruby("#{@attributes_name}.static(#{name.dump}, #{expression})")
    end

    def collect_splat_attributes(sort_attrs:)
      ruby("#{@attributes_name} = ::Slimi::Generator::SplatAttributes.new")
      yield
      append("#{@attributes_name}.render(sort_attrs: #{sort_attrs ? 'true' : 'false'})")
    end

    def splat_static_attribute(name, value, escape: true)
      ruby("#{@attributes_name}.static(#{name.dump}, #{escaped_static_value(value, escape).dump})")
    end

    def splat_code_attribute(name, escape, expression)
      ruby("#{@attributes_name}.code(#{name.dump}, #{escape ? 'true' : 'false'}, (#{expression}\n))")
    end

    def splat_attributes(expression)
      ruby("#{@attributes_name}.splat((#{expression}\n))")
    end

    def escaped_static_value(value, escape)
      escape ? ::CGI.escapeHTML(value) : value
    end

    def raw(expression)
      append("(#{expression}\n).to_s")
    end

    private

    def capture(offset, &)
      outer = @buffer_name
      @buffer_name = "#{@prefix}capture_#{offset}"
      generate_body(&)
    ensure
      @buffer_name = outer
    end

    def unused_prefix(template)
      return '_slimi_' unless template.include?('_slimi_')

      index = 1
      index += 1 while template.include?("_slimi#{index}_")
      "_slimi#{index}_"
    end
  end
end
