# frozen_string_literal: true

module Slimi
  class RubyScanner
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

    def interpolation
      return @scanner.pos if @scanner.skip(%r{[^{}'"%\\/\r\n#]*\}})

      depth = 1
      until @scanner.eos?
        case character = @scanner.getch
        when '{'
          depth += 1
        when '}'
          depth -= 1
          return @scanner.pos if depth.zero?
        when '"', "'", '`'
          return unless quoted?(character)
        end
      end
      nil
    end

    private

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
