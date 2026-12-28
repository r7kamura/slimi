# frozen_string_literal: true

module Slimi
  class RubyScanner
    INTERPOLATION_PREFIX = '"#{'

    def initialize(scanner, delimiters)
      @scanner = scanner
      @delimiters = delimiters
    end

    def script
      loop do
        line = @scanner.scan(/[^\r\n]*/).rstrip
        return @scanner.pos - (@scanner.matched_size - line.bytesize) unless line.end_with?(',', '\\')
        return unless @scanner.skip(/\r\n?|\n/) && !@scanner.eos?
      end
    end

    def attribute(closing)
      stack = []
      until @scanner.eos?
        break if stack.empty? && (@scanner.match?(/\s/) || (closing && @scanner.match?(closing)))

        next if @scanner.skip(/\\(?:\r\n?|\n)[ \t]*/)

        character = @scanner.getch
        if character == stack.last
          stack.pop
        elsif ['"', "'"].include?(character)
          return unless quoted?(character)
        elsif @delimiters.key?(character)
          stack << @delimiters.fetch(character)
        end
      end
      stack.empty?
    end

    def interpolation(limit)
      return @scanner.pos if @scanner.skip(%r{[^{}'"`%\\/\r\n#]*\}})

      require 'prism'
      start = @scanner.pos
      length = 64
      loop do
        fragment = @scanner.string.byteslice(start, [length, limit - start].min)
        closing = interpolation_closing(fragment)
        return @scanner.pos = start + closing.end_offset - INTERPOLATION_PREFIX.bytesize if closing
        return if start + length >= limit

        length *= 2
      end
    end

    private

    def interpolation_closing(fragment)
      depth = 0
      ::Prism.lex(INTERPOLATION_PREFIX + fragment).value.each do |token,|
        case token.type
        when :EMBEXPR_BEGIN then depth += 1
        when :EMBEXPR_END
          depth -= 1
          return token.location if depth.zero?
        end
      end
      nil
    end

    def quoted?(quote)
      until @scanner.eos?
        case @scanner.getch
        when quote then return true
        when '\\' then @scanner.getch
        end
      end
      false
    end
  end
end
