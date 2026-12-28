# frozen_string_literal: true

require 'slimi/indentation'
require 'strscan'

module Slimi
  class Scanner < ::StringScanner
    attr_reader :indent

    def start(tabsize)
      @tabsize = [tabsize, 1].max
      skip(/\uFEFF/) if string.encoding == ::Encoding::UTF_8
      read_indent
    end

    def finish_line
      skip(/[ \t]*/)
      return false unless eos? || skip(/\r\n?|\n/)

      read_indent
      true
    end

    def line_end?
      eos? || match?(/[\r\n]/)
    end

    def scan_block
      parent = indent
      last = pos
      loop do
        skip(/[^\r\n]*/)
        last = pos
        finish_line
        break if indent <= parent
      end
      last
    end

    private

    def read_indent
      skip(/(?:[ \t]*(?:\r\n?|\n))+/)
      spaces = scan(/[ \t]+/)
      @indent = if eos?
                  -1
                else
                  spaces ? Indentation.width(spaces, @tabsize) : 0
                end
    end
  end
end
