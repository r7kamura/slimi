# frozen_string_literal: true

require 'slimi/indentation'

module Slimi
  class TextIndent
    def initialize(node, markers, tabsize)
      @tabsize = [tabsize, 1].max
      @prefix = markers.empty? ? '' : node.content_location.slice[/\A[<>]+ ?/]
      @indent = initial_column(node) + @prefix.count(' ')
      @indent = ::Float::INFINITY if node.operator == ''
      @indent = nil if node.content_location.slice.delete_prefix(@prefix).start_with?("\r", "\n")
    end

    def normalize(text)
      text = text.delete_prefix(@prefix)
      @prefix = ''
      text.gsub(/(?:\r\n?|\n)([ \t]*)/) do
        next @indent ? "\n" : '' if Regexp.last_match.post_match.start_with?("\n", "\r")

        indentation(::Regexp.last_match(1))
      end
    end

    private

    def initial_column(node)
      operator = node.operator_location
      return node.content_location.start_character_column unless operator

      start = operator.source.line_starts[operator.start_line - 1]
      spaces = operator.source.text.byteslice(start...operator.start_byte_offset)
      Indentation.width(spaces, @tabsize) + node.content_location.start_byte_offset - operator.start_byte_offset
    end

    def indentation(spaces)
      width = Indentation.width(spaces, @tabsize)
      newline = @indent ? "\n" : ''
      @indent = [@indent || width, width].min
      newline + (' ' * (width - @indent))
    end
  end
end
