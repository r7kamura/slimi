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
        return ruby("#{@capture_buffer} << #{expression}") if @capture_buffer

        @source << "<%= #{expression} %>"
      end

      def text(value)
        return append(value.dump.gsub('%>', '%%>')) if @capture_buffer

        @source << value.gsub('<%', '<%%')
      end

      private

      def capture(offset)
        outer = @capture_buffer
        @capture_buffer = "#{@prefix}capture_#{offset}"
        ruby("#{@capture_buffer} = +''")
        yield
        ruby(@capture_buffer)
      ensure
        @capture_buffer = outer
      end
    end

    private

    def generator_class
      ErbGenerator
    end
  end
end
