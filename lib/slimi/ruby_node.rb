# frozen_string_literal: true

module Slimi
  module RubyNode
    attr_reader :content_location, :operator_location

    def operator
      operator_location&.slice
    end

    def ruby_source
      @ruby_source || content_location.slice
    end
  end
end
