# frozen_string_literal: true

module Slimi
  class TemplateError < Errors::SlimSyntaxError
    attr_reader :diagnostic

    def initialize(diagnostic)
      @diagnostic = diagnostic
      location = diagnostic.location
      super(
        column: location.start_character_column + 1,
        file_path: '(slim)',
        line: location.source.text.lines[location.start_line - 1].to_s,
        line_number: location.start_line
      )
    end

    private

    def error_type
      diagnostic.message
    end
  end
end
