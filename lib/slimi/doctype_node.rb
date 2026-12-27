# frozen_string_literal: true

module Slimi
  class DoctypeNode < Node
    attr_reader :type_location

    def initialize(location, type_location = nil)
      @type_location = type_location
      super(location)
    end

    def type
      type_location&.slice&.downcase
    end
  end
end
