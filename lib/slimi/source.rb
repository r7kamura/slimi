# frozen_string_literal: true

module Slimi
  class Source
    attr_reader :text

    def initialize(text)
      raise ::ArgumentError, 'expected a String' unless text.is_a?(::String)

      @text = text.frozen? ? text : text.dup.freeze
    end

    def location
      Location.new(self, 0, text.bytesize)
    end

    def find_encoding_error(filename: nil)
      return Diagnostic.new(Location.new(self, 0, 0), "unsupported encoding #{text.encoding}", filename:) unless text.encoding.ascii_compatible?
      return if text.valid_encoding?

      byte_offset = first_invalid_byte_offset
      location = Location.new(self, byte_offset, byte_offset + 1)
      Diagnostic.new(location, "invalid #{text.encoding} character", filename:)
    end

    def line_starts
      @line_starts ||= build_line_starts
    end

    def character_line_starts
      @character_line_starts ||= build_character_line_starts
    end

    def character_count(slice)
      slice.encoding.ascii_compatible? ? slice.length : slice.bytesize
    end

    private

    def first_invalid_byte_offset
      byte_offset = 0
      text.each_char do |character|
        break unless character.valid_encoding?

        byte_offset += character.bytesize
      end
      byte_offset
    end

    def build_character_line_starts
      starts = [0]
      line_starts.each_cons(2) do |first, last|
        starts << (starts.last + character_count(text.byteslice(first...last)))
      end
      starts.freeze
    end

    def build_line_starts
      starts = [0]
      lines = text.encoding.ascii_compatible? && text.valid_encoding? ? text : text.b
      lines = lines.gsub(/\r(?!\n)/, "\n") if lines.match?(/\r(?!\n)/)
      while (newline = lines.byteindex("\n", starts.last))
        starts << (newline + 1)
      end
      starts.freeze
    end
  end
end
