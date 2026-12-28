# frozen_string_literal: true

require 'temple'

module Slimi
  class Embedded
    include ::Temple::Mixins::Options

    define_options :asciidoc, :coffee, :css, :disable_engines, :enable_engines, :javascript, :markdown, :rdoc, :ruby, :sass, :scss, :textile

    def self.settings(options)
      self.options.to_h.merge(thread_options || {}).merge(options)
    end
  end
end
