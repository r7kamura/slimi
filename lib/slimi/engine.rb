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
      raise unless e.diagnostic.error_class

      raise syntax_error(e, source.lines[e.line_number - 1].to_s)
    end

    private

    def syntax_error(error, line)
      error.diagnostic.error_class.new(
        column: error.diagnostic.error_class == Errors::UnexpectedEosError ? line.length + 1 : error.column,
        file_path: options[:filename] || options[:file] || '(slim)',
        line:,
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
