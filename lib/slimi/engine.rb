# frozen_string_literal: true

require 'slimi'

module Slimi
  class Engine
    attr_reader :options

    def initialize(options = {})
      @options = Parser.options.merge(options)
    end

    def call(source)
      Slimi.compile(source, **options)
    rescue TemplateError => e
      error = syntax_error(e)
      raise error, error.message, ["#{error.file}:#{error.lineno}", *e.backtrace]
    end

    private

    def syntax_error(error)
      Parser::SyntaxError.new(
        column: error.column,
        error: error.diagnostic.message,
        file_path: options[:filename] || options[:file] || '(__TEMPLATE__)',
        line: error.diagnostic.error_class == Errors::UnexpectedEosError ? '' : error.line.chomp,
        line_number: error.line_number
      )
    end
  end
end
