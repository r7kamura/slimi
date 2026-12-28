# frozen_string_literal: true

require 'slimi/parser_helpers'

module Slimi
  class AttributeParser
    include ParserHelpers

    OPENING = /[({\[]/

    def initialize(source, scanner, ruby, filename:, attr_list_delims:, shortcut:, splat_prefix:)
      @source = source
      @scanner = scanner
      @ruby = ruby
      @filename = filename
      @delimiters = attr_list_delims || {}
      @opening = @delimiters.equal?(Parser::DELIMITERS) ? OPENING : ::Regexp.union(@delimiters.keys)
      @attribute_name = if @delimiters.equal?(Parser::DELIMITERS)
                          Parser::ATTRIBUTE
                        else
                          %r{[^\s"'<>/=#{::Regexp.escape(@delimiters.to_a.join)}]+}
                        end
      @shortcuts = shortcut || {}
      raise ::ArgumentError, 'empty marker' if splat_prefix.empty? || @shortcuts.key?('') || @delimiters.key?('')

      @splat = splat_prefix == '*' ? Parser::SPLAT : /#{::Regexp.escape(splat_prefix)}(?=\S)/
      @marker = shortcut_pattern
    end

    def shortcut
      marker = @scanner.check(@marker)
      @shortcuts.fetch(marker) if marker
    end

    def splat?
      @scanner.match?(@splat)
    end

    def smart_shortcut?
      definition = shortcut
      definition && (!definition[:attr] || @scanner.match?(/#{@marker}-*\p{Word}/))
    end

    def shortcuts
      attributes = []
      start = @scanner.pos
      while (marker = @scanner.scan(@marker))
        definition = @shortcuts.fetch(marker)
        each_shortcut_attribute(definition, start) do |name, content|
          attributes << ShorthandAttributeNode.new(location(start), name: name.to_s.dup, value: content.to_s.dup)
        end
        start = @scanner.pos
      end
      attributes
    end

    def parse_into(attributes, terminator: nil)
      previous = @scanner.pos
      @scanner.skip(/[ \t]*/)
      opening = @scanner.scan(@opening)
      closing = @delimiters[opening]
      loop do
        @scanner.skip(/\s+/) if closing
        return if closing && @scanner.skip(closing)

        start = @scanner.pos
        if (operator = token(@splat))
          expression = closing && @scanner.match?(closing) ? location(@scanner.pos) : ruby_value(closing || terminator)
          attributes << SplatNode.new(location(start), operator_location: operator, content_location: expression)
        elsif (name = token(@attribute_name)) && (closing || @scanner.match?(/[ \t]*=/))
          attributes << attribute(name, closing || terminator)
        elsif closing
          error("Expected attribute or #{closing}", attribute_error_offset, error_class: Errors::AttributeClosingDelimiterNotFoundError)
        else
          @scanner.pos = previous
          return
        end
        previous = @scanner.pos
        return unless closing || @scanner.skip(/[ \t]+/)
      end
    end

    private

    def shortcut_pattern
      return /[.#]/ if @shortcuts.equal?(Parser::SHORTCUTS)
      return /[.#]/ if @shortcuts.size == 2 && @shortcuts.key?('#') && @shortcuts.key?('.')

      ::Regexp.union(@shortcuts.keys.sort_by { |key| -key.size })
    end

    def each_shortcut_attribute(definition, start, &)
      attribute = definition[:attr]
      if attribute
        value = @scanner.scan(%r{(?:\p{Word}|-|/\d+|:[\w-]+)*})
        error('Illegal shortcut', start) if value.empty? && @scanner.match?(@marker)
        if attribute.is_a?(::Proc)
          attribute.call(value).each(&)
        else
          Array(attribute).each { |name| yield name, value }
        end
      end
      definition[:additional_attrs]&.each(&)
    end

    def attribute_error_offset
      return @scanner.pos unless @scanner.eos?

      @source.text.byteindex(/(?<![\r\n])[\r\n]+\z/) || @scanner.pos
    end

    def attribute(name, closing)
      @scanner.skip(/[ \t]*/)
      operator = token(/==?/)
      if operator
        @scanner.skip(/[ \t]*/)
        value = if @scanner.match?(/["']/)
                  string
                else
                  RubyExpressionNode.new(ruby_value(closing))
                end
      end
      span = operator ? location(name.start_byte_offset) : name
      AttributeNode.new(span, name: name.slice, name_location: name, operator_location: operator, value:, escape: !operator || operator.byte_length == 1)
    end

    def ruby_value(closing)
      start = @scanner.pos
      error('Unclosed Ruby expression', attribute_error_offset, error_class: Errors::RubyAttributeClosingDelimiterNotFoundError) unless @ruby.attribute(closing)
      error('Expected Ruby expression', error_class: Errors::InvalidEmptyAttributeError) if @scanner.pos == start
      location(start)
    end

    def string
      start = @scanner.pos
      quote = @scanner.getch
      parts = fragments(quote:, limit: @source.text.bytesize)
      unexpected_end('Unclosed attribute string') unless @scanner.skip(quote)
      parts ? InterpolatedStringNode.new(location(start), parts) : StringNode.new(location(start))
    end
  end
  private_constant :AttributeParser
end
