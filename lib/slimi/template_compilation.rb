# frozen_string_literal: true

require 'slimi'

module Slimi
  module TemplateCompilation
    private

    def compile_template(source, **options)
      options = Parser.options.merge(options)
      Slimi.compile(source, **options)
    rescue TemplateError => e
      error = syntax_error(e)
      raise error, error.message, ["#{error.file}:#{error.lineno}", *e.backtrace]
    end

    def syntax_error(error)
      Parser::SyntaxError.new(
        column: error.column,
        error: error.error,
        file_path: error.file,
        line: error.diagnostic.error_class == Errors::UnexpectedEosError ? '' : error.line.chomp,
        line_number: error.line_number
      )
    end
  end
end
