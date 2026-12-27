# frozen_string_literal: true

module Slimi
  class ScriptNode < ContainerNode
    include RubyNode

    attr_reader :whitespace_control_location

    def initialize(location, body, content_location:, operator_location:, whitespace_control_location: nil, ruby_source: nil)
      @content_location = content_location
      @operator_location = operator_location
      @ruby_source = ruby_source&.freeze
      @whitespace_control_location = whitespace_control_location
      super(location, body)
    end
  end
end
