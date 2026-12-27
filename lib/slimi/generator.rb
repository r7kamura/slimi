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

    def initialize
      @source = +''
    end

    def generate(template)
      @prefix = unused_prefix(template) if template.include?('_slimi_')
      code("_slimi_buffer = +''")
      yield
      code('_slimi_buffer')
    end

    def ruby(source)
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

    def raw(expression)
      code("_slimi_buffer << (#{expression}\n).to_s")
    end

    private

    def code(statement)
      return ruby(statement) unless @prefix

      ruby(statement.sub(/\A(?:_slimi_buffer << )?_slimi_/) { |prefix| prefix.gsub('_slimi_', @prefix) })
    end

    def unused_prefix(template)
      index = 1
      index += 1 while template.include?("_slimi#{index}_")
      "_slimi#{index}_"
    end
  end
end
