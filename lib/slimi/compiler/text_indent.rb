# frozen_string_literal: true

module Slimi
  class Compiler
    class TextIndent
      def initialize(node, markers, tabsize)
        @tabsize = [tabsize, 1].max
        @prefix = markers.empty? ? '' : node.content_location.slice[/\A[<>]+ ?/]
        @indent = node.content_location.start_character_column + @prefix.count(' ')
        @indent = ::Float::INFINITY if node.operator == ''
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
        width = line.each_char.reduce(0) do |column, character|
          case character
          when ' ' then column + 1
          when "\t" then column + @tabsize - (column % @tabsize)
          else column
          end
        end
        newline = @indent ? "\n" : ''
        @indent = [@indent || width, width].min
        newline + (' ' * (width - @indent))
      end
    end
  end
end
