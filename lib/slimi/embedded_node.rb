# frozen_string_literal: true

module Slimi
  class EmbeddedNode < ContainerNode
    attr_reader :attributes, :name, :name_location

    def initialize(location, body, name:, attributes: [], name_location: nil)
      @attributes = attributes.freeze
      @name = name.freeze
      @name_location = name_location
      super(location, body)
    end

    private

    def each_direct_node(&)
      attributes.each(&)
      super
    end
  end
end
