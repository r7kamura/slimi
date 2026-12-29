# frozen_string_literal: true

module Slimi
  class InterpolatedStringNode < StringNode
    attr_reader :body

    def initialize(location, body)
      @body = body.freeze
      super(location)
    end

    private

    def each_direct_node(&)
      body.each(&)
    end
  end
end
