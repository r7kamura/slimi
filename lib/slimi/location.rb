# frozen_string_literal: true

module Slimi
  class Location
    attr_reader :source, :start_byte_offset, :end_byte_offset

    def initialize(source, start_byte_offset, end_byte_offset)
      raise ::RangeError unless start_byte_offset.between?(0, end_byte_offset) && end_byte_offset <= source.text.bytesize

      @source = source
      @start_byte_offset = start_byte_offset
      @end_byte_offset = end_byte_offset
      freeze
    end

    def slice
      source.text.byteslice(start_byte_offset...end_byte_offset)
    end

    def byte_subrange(range)
      first = resolve_byte_offset(range.begin || 0)
      last = range.end ? resolve_byte_offset(range.end) : byte_length
      last += 1 if range.end && !range.exclude_end?
      raise ::RangeError, "#{range} is outside a location of #{byte_length} bytes" unless first.between?(0, last) && last <= byte_length

      self.class.new(source, start_byte_offset + first, start_byte_offset + last)
    end

    def byte_length
      end_byte_offset - start_byte_offset
    end

    def character_length
      end_character_offset - start_character_offset
    end

    def start_character_offset
      character_offset_at(start_byte_offset)
    end

    def end_character_offset
      character_offset_at(end_byte_offset)
    end

    def start_byte_column
      start_byte_offset - source.line_starts[start_line - 1]
    end

    def end_byte_column
      end_byte_offset - source.line_starts[end_line - 1]
    end

    def start_line
      line_at(start_byte_offset)
    end

    def start_character_column
      character_column_at(start_byte_offset)
    end

    def end_line
      line_at(end_byte_offset)
    end

    def end_character_column
      character_column_at(end_byte_offset)
    end

    private

    def resolve_byte_offset(offset)
      offset.negative? ? offset + byte_length : offset
    end

    def line_at(offset)
      starts = source.line_starts
      starts.bsearch_index { |start| start > offset } || starts.size
    end

    def character_offset_at(byte_offset)
      return byte_offset if source.text.ascii_only?

      index = line_at(byte_offset) - 1
      source.character_line_starts[index] + character_column_at(byte_offset, index)
    end

    def character_column_at(byte_offset, index = line_at(byte_offset) - 1)
      source.character_count(source.text.byteslice(source.line_starts[index]...byte_offset))
    end
  end
end
