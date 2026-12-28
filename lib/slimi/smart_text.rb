# frozen_string_literal: true

module Slimi
  class SmartText
    def initialize(options)
      @begin_chars = options.fetch(:smart_text_begin_chars, ',.;:!?)]}')
      @end_chars = options.fetch(:smart_text_end_chars, '([{')
      @escape = options.fetch(:smart_text_escaping, true) && !options[:disable_escape]
    end

    def surround(nodes, index, generator)
      node = nodes[index]
      return yield if verbatim?(node)

      text = node.content_location.slice
      previous = nodes[index - 1] if index.positive?
      generator.content("\n") if previous && !previous.is_a?(TextNode) && !previous.is_a?(InterpolatedTextNode) && !@begin_chars.include?(text[0].to_s)
      yield
      generator.content("\n") if nodes[index + 1] && !@end_chars.include?(text[-1].to_s)
    end

    def escape(node, text)
      return text if !@escape || verbatim?(node)

      ::CGI.escapeHTML(text).gsub(/&amp;((?:[a-z][a-z0-9]*|#x[0-9a-f]+|#\d+);)/i, '&\1')
    end

    private

    def verbatim?(node)
      %w[| '].include?(node.operator)
    end
  end
end
