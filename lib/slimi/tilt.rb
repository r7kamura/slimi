# frozen_string_literal: true

require 'slimi'
require 'tilt'

module Slimi
  class Template < ::Tilt::Template
    def prepare
      metadata[:mime_type] = options.fetch(:mime_type, 'text/html')
      @source = Engine.new(options.merge(file: file || options[:file])).call(data)
    end

    def precompiled_template(_locals = {})
      @source
    end
  end
end

Tilt.register(Slimi::Template, 'slimi')
