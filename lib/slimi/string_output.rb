# frozen_string_literal: true

module Slimi
  module StringOutput
    def self.append(buffer, expression)
      "#{buffer} << #{expression}"
    end

    def self.initial_value(pending_text, _options)
      literal = pending_text.dump
      pending_text.clear
      "#{literal}.freeze.dup"
    end

    def self.inline_attributes?
      true
    end
  end
end
