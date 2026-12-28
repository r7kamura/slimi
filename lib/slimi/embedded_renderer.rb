# frozen_string_literal: true

require 'tilt'

module Slimi
  class EmbeddedRenderer
    def initialize(name, options)
      @name = name.to_sym
      @options = Embedded.settings(options)
    end

    def render(text)
      template = ::Tilt[@name]
      raise ::Temple::FilterError, "Tilt engine #{@name} is not available." unless template

      output = template.new(template_options) { text }.render
      stylesheet? ? output.chomp : output
    end

    private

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
