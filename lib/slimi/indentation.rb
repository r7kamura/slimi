# frozen_string_literal: true

module Slimi
  module Indentation
    def self.width(spaces, tabsize)
      return spaces.bytesize unless spaces.include?("\t")

      spaces.each_byte.reduce(0) do |column, byte|
        byte == "\t".ord ? column + tabsize - (column % tabsize) : column + 1
      end
    end
  end
end
