# frozen_string_literal: true

module Slimi
  class AttributeNode < Node
    attr_reader :name, :name_location, :operator_location, :value

    def initialize(location, name:, name_location: nil, operator_location: nil, value: nil, escape: true)
      @name = name.freeze
      @name_location = name_location
      @operator_location = operator_location
      @value = value
      @escape = escape
      super(location)
    end

    def escape?
      @escape
    end

    private

    def each_direct_node
      yield value if value
    end
  end
end
