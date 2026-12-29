# frozen_string_literal: true

module Slimi
  class EmbeddedRenderer
    def initialize(name, options)
      @name = name.to_sym
      @options = options
    end

    def render(text)
      output = template_class.new(template_options) { text }.render
      stylesheet? ? output.chomp : output
    end

    private

    def template_class
      require 'tilt'

      ::Tilt[@name] || raise(Errors::CompileError, "Tilt engine #{@name} is not available.")
    rescue ::LoadError => e
      raise Errors::CompileError, "Install the tilt gem to render #{@name}" if e.path == 'tilt'

      raise Errors::CompileError, "Install a Tilt converter for #{@name} (#{e.message})"
    end

    def template_options
      settings = { default_encoding: 'utf-8' }.merge(@options[@name] || {})
      settings[:style] = @options[:pretty] ? :expanded : :compressed if stylesheet?
      settings
    end

    def stylesheet?
      %i[sass scss].include?(@name)
    end
  end
end
