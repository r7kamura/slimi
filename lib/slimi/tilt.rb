# frozen_string_literal: true

require 'slimi'
require 'slimi/template_compilation'
require 'slimi/template_line_map'
require 'tilt'

module Slimi
  class Template < ::Tilt::Template
    include TemplateCompilation

    def prepare
      metadata[:mime_type] = options.fetch(:mime_type, 'text/html')
      source_map = {}
      @source = compile_template(data, **options, file:, source_map:)
      @template_lines = TemplateLineMap.new(source_map).call(@source, line)
    end

    def evaluate(...)
      super
    rescue ::SyntaxError => e
      message = translated_syntax_message(e)
      raise if message == e.message

      raise e, message, e.backtrace
    rescue ::StandardError, ::ScriptError => e
      translate_backtrace(e)
      raise
    end

    def precompiled_template(_locals = {})
      @source
    end

    private

    def translated_syntax_message(error)
      error.message.sub(/\A#{::Regexp.escape(eval_file)}:(\d+):/) do |prefix|
        generated_line = ::Regexp.last_match(1).to_i
        number = @template_lines.reverse_each.find { |line, _| line <= generated_line }&.last
        number ? "#{eval_file}:#{number}:" : prefix
      end
    end

    def translate_backtrace(error)
      return if error.frozen?

      locations = error.backtrace_locations
      index = locations&.index { |location| location.path == eval_file }
      return unless index

      line_number = locations[index].lineno
      number = @template_lines[line_number]
      return unless number && number != line_number

      trace = error.backtrace.dup
      prefix = "#{eval_file}:#{line_number}:"
      return unless trace[index]&.start_with?(prefix)

      trace[index] = "#{eval_file}:#{number}:#{trace[index].delete_prefix(prefix)}"
      error.set_backtrace(trace)
    end
  end
end

Tilt.register(Slimi::Template, 'slimi', 'slim')
