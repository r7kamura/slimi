# frozen_string_literal: true

require 'slimi'
require 'slimi/template_line_map'
require 'tilt'

module Slimi
  class Template < ::Tilt::Template
    def prepare
      metadata[:mime_type] = options.fetch(:mime_type, 'text/html')
      source_map = {}
      @source = Engine.new(options.merge(file:, source_map:)).call(data)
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
        number = @template_lines[::Regexp.last_match(1).to_i]
        number ? "#{eval_file}:#{number}:" : prefix
      end
    end

    def translate_backtrace(error)
      location = error.backtrace_locations&.first
      return unless location&.path == eval_file && !error.frozen?

      number = @template_lines[location.lineno]
      return unless number && number != location.lineno

      first, *rest = error.backtrace
      prefix = "#{eval_file}:#{location.lineno}:"
      return unless first&.start_with?(prefix)

      error.set_backtrace(["#{eval_file}:#{number}:#{first.delete_prefix(prefix)}", *rest])
    end
  end
end

Tilt.register(Slimi::Template, 'slimi', 'slim')
