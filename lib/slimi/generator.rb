# frozen_string_literal: true

require 'cgi/escape'

module Slimi
  class Generator
    class Attributes
      def initialize
        @attributes = {}
      end

      def add(name, value)
        if name == 'data' && value.is_a?(::Hash)
          expand(name, value)
        else
          store(name, value)
        end
      end

      def render(sort_attrs:)
        sort_attrs ? @attributes.sort.map(&:last).join : @attributes.values.join
      end

      private

      def expand(name, value)
        if value.is_a?(::Hash)
          value.each { |key, child| expand("#{name}-#{key}", child) }
        else
          store(name, value.equal?(true) ? true : value.to_s)
        end
      end

      def store(name, value)
        rendered = Generator.attribute(name, value)
        return if rendered.empty?

        raise Errors::InvalidAttributeNameError, "Invalid attribute name '#{name}' was rendered" if %r{[\s\0"'>/=]}.match?(name)
        raise Errors::MultipleAttributesError, "Multiple #{name} attributes specified" if @attributes.key?(name)

        @attributes[name] = rendered
      end
    end

    def self.attribute(name, value)
      if name == 'class'
        value = value.to_s
        return '' if value.empty?
      else
        return '' unless value

        value = '' if value.equal?(true)
      end
      %( #{name}="#{::CGI.escapeHTML(value.to_s)}")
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
        value = value.is_a?(::Array) ? value.join(' ') : value.to_s
        store('class', escape_html(escape, value)) unless value.empty?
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

    def initialize
      @source = +"_slimi_buffer = +''\n"
      @tag_index = 0
    end

    class DynamicTagAttributes < SplatAttributes
      def extract_tag(default_tag)
        tag = @attributes.delete('tag').to_s
        tag.empty? ? default_tag : tag
      end
    end

    def open_dynamic_tag(default_tag, sort_attrs:)
      @tag_index += 1
      name = "_slimi_tag_#{@tag_index}"
      code('_slimi_attributes = ::Slimi::Generator::DynamicTagAttributes.new')
      yield
      code("#{name} = _slimi_attributes.extract_tag(#{default_tag.dump})")
      code("_slimi_buffer << '<' << #{name} << _slimi_attributes.render(sort_attrs: #{sort_attrs ? 'true' : 'false'})")
      name
    end

    def close_dynamic_tag(name)
      code("_slimi_buffer << '</' << #{name} << '>'")
    end

    def code(source)
      @source << source << "\n"
    end

    def text(value)
      code("_slimi_buffer << #{value.dump}")
    end

    def escaped(expression)
      code("_slimi_buffer << ::CGI.escapeHTML((#{expression}\n).to_s)")
    end

    def collect_attributes(sort_attrs:)
      @collecting_attributes = true
      code('_slimi_attributes = ::Slimi::Generator::Attributes.new')
      yield
      code("_slimi_buffer << _slimi_attributes.render(sort_attrs: #{sort_attrs ? 'true' : 'false'})")
      @collecting_attributes = false
    end

    def literal_attribute(name, value)
      return dynamic_attribute(name, value.dump) if @collecting_attributes

      text(Generator.attribute(name, value))
    end

    def class_expression(expression)
      "::Slimi::Generator.class_names([#{expression}\n])"
    end

    def class_attribute(expressions)
      return dynamic_attribute('class', expressions.first) if expressions.one?

      dynamic_attribute('class', "[#{expressions.join(', ')}].reject(&:empty?).join(' ')")
    end

    def dynamic_attribute(name, expression)
      return code("_slimi_attributes.add(#{name.dump}, (#{expression}\n))") if @collecting_attributes

      code("_slimi_buffer << ::Slimi::Generator.attribute(#{name.dump}, (#{expression}\n))")
    end

    def collect_splat_attributes(sort_attrs:)
      code('_slimi_attributes = ::Slimi::Generator::SplatAttributes.new')
      yield
      code("_slimi_buffer << _slimi_attributes.render(sort_attrs: #{sort_attrs ? 'true' : 'false'})")
    end

    def splat_static_attribute(name, value, escape: true)
      code("_slimi_attributes.static(#{name.dump}, #{escaped_static_value(value, escape).dump})")
    end

    def splat_code_attribute(name, escape, expression)
      code("_slimi_attributes.code(#{name.dump}, #{escape ? 'true' : 'false'}, (#{expression}\n))")
    end

    def splat_attributes(expression)
      code("_slimi_attributes.splat((#{expression}\n))")
    end

    def escaped_static_value(value, escape)
      escape ? ::CGI.escapeHTML(value) : value
    end

    def raw(expression)
      code("_slimi_buffer << (#{expression}\n).to_s")
    end

    def finish
      @source << "_slimi_buffer\n"
    end
  end
end
