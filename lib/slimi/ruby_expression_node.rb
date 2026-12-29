# frozen_string_literal: true

module Slimi
  class RubyExpressionNode < Node
    include RubyNode

    def initialize(location, content_location: location, operator_location: nil, ruby_source: nil)
      @content_location = content_location
      @operator_location = operator_location
      @ruby_source = ruby_source&.freeze
      super(location)
    end
  end
end
