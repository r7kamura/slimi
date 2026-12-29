# frozen_string_literal: true

module Slimi
  class ShorthandAttributeNode < Node
    attr_reader :name, :value

    def initialize(location, name:, value:)
      @name = name.freeze
      @value = value.freeze
      super(location)
    end
  end
end
