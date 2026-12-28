# frozen_string_literal: true

require 'slimi'
require 'slimi/compiler'

module Slimi
  class Engine
    extend ::Temple::Mixins::ClassOptions
    extend ::Temple::Mixins::ThreadOptions
    disable_option_validator!

    attr_reader :options

    def initialize(options = {})
      @options = self.class.options.to_h.merge(self.class.thread_options || {}).merge(options)
    end

    def call(source)
      compiler_class.new(options, generator_class:).call(source)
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

    def compiler_class
      Compiler
    end

    def generator_class
      Generator
    end
  end
end
