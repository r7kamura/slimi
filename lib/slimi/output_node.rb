# frozen_string_literal: true

module Slimi
  class OutputNode < ScriptNode
    def initialize(location, body, escape:, **)
      @escape = escape
      super(location, body, **)
    end

    def escape?
      @escape
    end
  end
end
