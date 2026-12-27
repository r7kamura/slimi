# frozen_string_literal: true

module Slimi
  class HtmlCommentNode < ContainerNode
    attr_reader :condition

    def initialize(location, body, condition: nil)
      @condition = condition&.freeze
      super(location, body)
    end
  end
end
