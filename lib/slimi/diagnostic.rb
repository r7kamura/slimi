# frozen_string_literal: true

module Slimi
  class Diagnostic
    attr_reader :detail, :error_class, :filename, :location, :message

    def initialize(location, detail, error_class: nil, filename: nil, message: detail)
      @detail = detail.freeze
      @error_class = error_class
      @filename = filename&.dup&.freeze
      @location = location
      @message = message.freeze
      freeze
    end
  end
end
