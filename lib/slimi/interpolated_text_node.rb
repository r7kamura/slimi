# frozen_string_literal: true

module Slimi
  class InterpolatedTextNode < ContainerNode
    attr_reader :content_location, :operator_location

    def initialize(location, body, content_location: location, operator_location: nil)
      @content_location = content_location
      @operator_location = operator_location
      super(location, body)
    end

    def operator
      operator_location&.slice
    end
  end
end
