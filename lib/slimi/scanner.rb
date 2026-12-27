# frozen_string_literal: true

require 'strscan'

module Slimi
  class Scanner < ::StringScanner
    attr_reader :indent

    def start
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
      width = skip(/[ \t]+/)
      @indent = if eos?
                  -1
                else
                  width ? width + (3 * matched.count("\t")) : 0
                end
    end
  end
end
