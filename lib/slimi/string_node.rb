# frozen_string_literal: true

module Slimi
  class StringNode < Node
    def opening_location
      location.byte_subrange(0...1)
    end

    def closing_location
      location.byte_subrange(-1..)
    end

    def content_location
      location.byte_subrange(1...-1)
    end
  end
end
