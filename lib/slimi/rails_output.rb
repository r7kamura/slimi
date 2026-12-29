# frozen_string_literal: true

module Slimi
  module RailsOutput
    def self.append(buffer, expression)
      "#{buffer}.safe_concat(#{expression})"
    end

    def self.initial_value(_pending_text, options)
      options[:streaming] ? 'output_buffer || ::ActionView::OutputBuffer.new' : '::ActionView::OutputBuffer.new'
    end

    def self.inline_attributes?
      false
    end
  end
end
