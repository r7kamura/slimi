# frozen_string_literal: true

module Slimi
  class UnsupportedFeatureError < ::StandardError
    attr_reader :location

    def initialize(node, feature)
      @location = node.location
      super("Unsupported #{feature} at line #{location.start_line}")
    end
  end
end
