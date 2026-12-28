# frozen_string_literal: true

module Slimi
  class Diagnostic
    attr_reader :error_class, :location, :message

    def initialize(location, message, error_class: nil)
      @error_class = error_class
      @location = location
      @message = message.freeze
      freeze
    end
  end
end
