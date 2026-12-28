# frozen_string_literal: true

require 'slimi/engine'

module Slimi
  class ErbConverter < Engine
    class ErbGenerator < Generator
      def generate_body
        yield
        @source
      end

      def ruby(source)
        @source << "<% #{source} %>"
      end

      def append(expression)
        @source << "<%= #{expression} %>"
      end

      def text(value)
        @source << value.gsub('<%', '<%%')
      end
    end

    private

    def generator_class
      ErbGenerator
    end
  end
end
