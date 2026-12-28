# frozen_string_literal: true

module Slimi
  module ParserHelpers
    private

    def location(start, finish = @scanner.pos)
      Location.new(@source, start, finish)
    end

    def token(pattern)
      start = @scanner.pos
      location(start) if @scanner.skip(pattern)
    end

    def error(detail, offset = @scanner.pos, error_class: nil)
      message = @filename ? "#{@filename}: #{detail}" : detail
      throw :syntax_error, ParseResult.new(errors: [Diagnostic.new(location(offset, offset), detail, error_class:, filename: @filename, message:)])
    end

    def unexpected_end(message)
      last = @source.text.byterindex(/[^\r\n]/)
      start = @source.line_starts.reverse_each.find { |offset| offset <= last }
      error(message, start, error_class: Errors::UnexpectedEosError)
    end

    def fragments(limit:, quote: nil)
      start = @scanner.pos
      parts = nil
      depth = 0
      while @scanner.pos < limit
        break if quote && depth.zero? && @scanner.match?(quote)

        if @scanner.skip('\\')
          @scanner.getch
        elsif quote && @scanner.skip('{')
          depth += 1
        elsif quote && depth.positive? && @scanner.skip('}')
          depth -= 1
        elsif @scanner.match?('#{')
          first = @scanner.pos
          expression = interpolation(limit)
          unless expression
            unexpected_end('Unclosed attribute string') if quote
            @scanner.pos = limit
            break
          end
          parts ||= []
          parts << TextNode.new(location(start, first)) if first > start
          parts << expression
          start = @scanner.pos
        else
          @scanner.skip(/[^{}#\\'"\r\n]+/) || @scanner.getch
        end
      end
      parts << TextNode.new(location(start)) if parts && @scanner.pos > start
      parts
    end

    def interpolation(limit)
      start = @scanner.pos
      @scanner.skip('#{')
      last = @ruby.interpolation(limit)
      return unless last && last <= limit

      raw = @source.text.byteslice(start + 2, 1) == '{' && @source.text.byteslice(last - 2, 1) == '}'
      first = start + (raw ? 3 : 2)
      InterpolationNode.new(location(start), operator_location: location(start, first), content_location: location(first, last - (raw ? 2 : 1)), escape: !raw)
    end
  end
  private_constant :ParserHelpers
end
