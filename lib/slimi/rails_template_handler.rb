# frozen_string_literal: true

require 'slimi/template_compilation'

module Slimi
  # Render Slim template in response to requests from Rails.
  class RailsTemplateHandler
    def initialize(**options)
      @options = options
    end

    def supports_streaming?
      true
    end

    # @param [ActionView::Template] template
    # @param [String, nil] source
    # @return [String]
    def call(template, source = nil)
      Renderer.new(
        options: @options,
        source:,
        template:
      ).call
    end

    # Render HTML from given source and options.
    class Renderer
      include TemplateCompilation

      # @param [String] source
      # @param [ActionView::Template] template
      def initialize(
        options:,
        source:,
        template:
      )
        @options = options
        @source = source
        @template = template
      end

      # @return [String]
      def call
        compile_template(source, **compiler_options)
      end

      private

      # @return [Hash{Symbol => Object}]
      def compiler_options
        @options.merge(default_options, amble_options)
      end

      # @return [Hash{Symbol => Object}]
      def default_options
        {
          buffer: '@output_buffer',
          disable_capture: true,
          file: @template.identifier,
          rails: true,
          streaming: true,
          use_html_safe: true
        }
      end

      # @return [Hash{Symbol => Object}]
      def amble_options
        if with_annotate_rendered_view_with_filenames?
          {
            postamble: "<!-- END #{@template.short_identifier} -->\n",
            preamble: "<!-- BEGIN #{@template.short_identifier} -->\n"
          }
        else
          {}
        end
      end

      # @return [String]
      def source
        @source || @template.source
      end

      # @return [Boolean]
      def with_annotate_rendered_view_with_filenames?
        ::ActionView::Base.try(:annotate_rendered_view_with_filenames) && @template.format == :html
      end
    end
  end
end
