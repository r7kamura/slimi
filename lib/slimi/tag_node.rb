# frozen_string_literal: true

module Slimi
  class TagNode < ContainerNode
    attr_reader :attributes, :name, :name_location, :self_closing_location, :whitespace_control_location

    def initialize(location, body, name:, attributes: [], name_location: nil, self_closing_location: nil, whitespace_control_location: nil)
      @attributes = attributes.freeze
      @name = name.freeze
      @name_location = name_location
      @self_closing_location = self_closing_location
      @whitespace_control_location = whitespace_control_location
      super(location, body)
    end

    def implicit?
      name_location.nil?
    end

    def self_closing?
      !self_closing_location.nil?
    end

    private

    def each_direct_node(&)
      attributes.each(&)
      super
    end
  end
end
