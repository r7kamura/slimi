# frozen_string_literal: true

require 'slimi'
require 'tilt'

module Slimi
  class Template < ::Tilt::Template
    def prepare
      metadata[:mime_type] = options.fetch(:mime_type, 'text/html')
      source_map = {}
      @source = Engine.new(options.merge(file: file || options[:file], source_map:)).call(data)
      @template_lines = template_lines(source_map)
    end

    def evaluate(...)
      super
    rescue ::StandardError, ::ScriptError => e
      translate_backtrace(e)
      raise
    end

    def precompiled_template(_locals = {})
      @source
    end

    private

    def template_lines(source_map)
      return {} if source_map.empty?

      lines = {}
      offset = 0
      @source.each_line.with_index(line) do |ruby, number|
        if (location = source_map[offset])
          location.slice.each_line.with_index do |_, index|
            lines[number + index] = line + location.start_line + index - 1
          end
        end
        offset += ruby.bytesize
      end
      lines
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
