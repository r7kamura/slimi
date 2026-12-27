# frozen_string_literal: true

require 'cgi/escape'

module Slimi
  class Generator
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
      @source = +"_slimi_buffer = +''\n"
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

    def literal_attribute(name, value)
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
      code("_slimi_buffer << ::Slimi::Generator.attribute(#{name.dump}, (#{expression}\n))")
    end

    def raw(expression)
      code("_slimi_buffer << (#{expression}\n).to_s")
    end

    def finish
      @source << "_slimi_buffer\n"
    end
  end
end
