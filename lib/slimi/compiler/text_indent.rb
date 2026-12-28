# frozen_string_literal: true

module Slimi
  class Compiler
    class TextIndent
      def initialize(node, markers)
        @prefix = markers.empty? ? '' : node.content_location.slice[/\A[<>]+ ?/]
        @indent = node.content_location.start_character_column + @prefix.count(' ')
        @indent = nil if node.content_location.slice.delete_prefix(@prefix).start_with?("\r", "\n")
      end

      def normalize(text)
        text = text.delete_prefix(@prefix)
        @prefix = ''
        text.gsub(/(?:\r\n?|\n)[ \t]*/) do |line|
          next @indent ? "\n" : '' if Regexp.last_match.post_match.start_with?("\n", "\r")

          indentation(line)
        end
      end

      private

      def indentation(line)
        width = line.count(' ') + (line.count("\t") * 4)
        newline = @indent ? "\n" : ''
        @indent = [@indent || width, width].min
        newline + (' ' * (width - @indent))
      end
    end
  end
end
