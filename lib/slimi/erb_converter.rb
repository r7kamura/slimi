# frozen_string_literal: true

require 'slimi/engine'
require 'slimi/erb_compiler'

module Slimi
  class ErbConverter < Engine
    class ErbGenerator < Generator
      attr_writer :break_after_opening

      def generate(template)
        text(template[/\A(?:[ \t]*\r?\n)*/].gsub(/[ \t\r]/, ''))
        super
      end

      def enter_tag(name)
        super
        newline if @break_after_opening
        @break_after_opening = false
      end

      def newline
        text("\n") unless @capture_buffer
      end

      def content(value)
        super(value.gsub("\n", "\n\n"))
      end

      def escaped(expression)
        return super if @capture_buffer || @use_html_safe
        return raw(expression) if @options[:disable_escape]

        append("::Temple::Utils.escape_html((#{expression}))")
      end

      def raw(expression)
        return super if @capture_buffer

        append(expression)
      end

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

    def compiler_class
      ErbCompiler
    end

    def generator_class
      ErbGenerator
    end
  end
end
