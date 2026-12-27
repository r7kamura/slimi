# frozen_string_literal: true

module Slimi
  class InterpolationNode < RubyExpressionNode
    def initialize(location, content_location:, escape:, **)
      @escape = escape
      super(location, content_location:, **)
    end

    def escape?
      @escape
    end
  end
end
