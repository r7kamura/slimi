# frozen_string_literal: true

module Slimi
  class Generator
    class Pretty
      INDENT_TAGS = %w[
        article aside audio base body datalist dd div dl doctype dt fieldset figure footer form h1 h2 h3 h4 h5 h6
        head header hgroup hr html li link meta nav ol option p rp rt ruby script section style table tbody
        td tfoot th thead tr ul video
      ].freeze
      PRE_TAGS = %w[code pre textarea].freeze

      def initialize(options)
        @indent = options.fetch(:indent, '  ').to_s
        @xml = options[:xml]
        @indent_tags = options.fetch(:indent_tags, INDENT_TAGS)
        @pre_tags = @xml ? [] : options.fetch(:pre_tags, PRE_TAGS)
        @pre_pattern = ::Regexp.union(@pre_tags.map { |name| "<#{name}" })
        @depth = 0
        @preserve_depth = nil
      end

      def tag(name)
        return '' if @preserve_depth

        block = @xml || @indent_tags.include?(name)
        newline = !@indent_next.nil? && (@indent_next || block)
        @indent_next = block
        newline ? indentation : ''
      end

      def enter(name)
        @depth += 1
        @preserve_depth = @depth if !@preserve_depth && @pre_tags.include?(name)
      end

      def leave(name)
        @preserve_depth = nil if @preserve_depth == @depth
        @depth -= 1
        tag(name)
      end

      def text(value)
        return value if @preserve_depth

        newline = @indent_next
        @indent_next = false
        return value if @pre_pattern.match?(value)

        self.class.indent(value, newline, indentation)
      end

      def expression(source)
        return source if @preserve_depth

        newline = @indent_next
        @indent_next = false
        "::Slimi::Generator::Pretty.dynamic((#{source}\n), #{newline.inspect}, #{indentation.dump}, #{@pre_pattern.inspect})"
      end

      def self.dynamic(value, newline, indentation, pre_pattern)
        text = value.to_s
        return text if pre_pattern.match?(text)

        level = text.scan(/^\s*/).map(&:size).min
        result = indent(level.positive? ? text.gsub(/(?!\A)^\s{#{level}}/, '') : text, newline, indentation)
        text.respond_to?(:html_safe?) && text.html_safe? ? result.html_safe : result
      end

      def self.indent(text, newline, indentation)
        text = text.sub(/\A\s*/, "\n") if newline
        text.gsub("\n", indentation)
      end

      private

      def indentation
        "\n#{@indent * @depth}"
      end
    end
  end
end
