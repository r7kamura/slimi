# frozen_string_literal: true

module Slimi
  class TemplateError < Errors::SlimSyntaxError
    attr_reader :diagnostic

    def initialize(diagnostic)
      @diagnostic = diagnostic
      location = diagnostic.location
      super(
        column: location.start_character_column,
        file_path: '(__TEMPLATE__)',
        line: source_line(location),
        line_number: location.start_line
      )
    end

    private

    def source_line(location)
      starts = location.source.line_starts
      location.source.text.byteslice(starts[location.start_line - 1]...starts[location.start_line])
    end

    def error_type
      diagnostic.message
    end
  end
end
