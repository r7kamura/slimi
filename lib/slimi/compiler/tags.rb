# frozen_string_literal: true

require 'slimi/compiler/attributes'
require 'slimi/compiler/text_indent'
require 'slimi/translation'

module Slimi
  class Compiler
    module Tags
      include Attributes

      private

      def visit_tag(node)
        return visit_body(Partial.new(@options).parse(node)) if node.name == 'include' && @options[:include_dirs]

        with_spaces(whitespace_markers(node) + whitespace_markers(inline_output(node))) { render_tag(node) }
      end

      def whitespace_markers(node)
        node&.whitespace_control_location&.slice.to_s
      end

      def render_tag(node)
        if node.implicit? && node.attributes.first.is_a?(SplatNode)
          visit_dynamic_tag(node)
        else
          @generator.before_tag(node.name)
          @generator.text("<#{node.name}")
          visit_attributes(node.attributes)
          visit_tag_body(node) { @generator.text("</#{node.name}>") }
        end
      end

      def visit_dynamic_tag(node)
        @generator.before_tag(nil)
        name = @generator.open_dynamic_tag(node.name, sort_attrs: @sort_attrs) do
          node.attributes.each { |attribute| visit_splat_attribute(attribute) }
        end
        visit_tag_body(node, nil) { @generator.close_dynamic_tag(name) }
        @generator.ruby('end')
      end

      def visit_tag_body(node, name = node.name)
        if node.self_closing? || (node.body.all?(SlimCommentNode) && autoclose?(node.name))
          @generator.text(html_format == :html ? '>' : ' />')
          return
        end

        @generator.text('>')
        @generator.enter_tag(name)
        if inline_output(node)
          visit_output(node.body, 0)
        else
          visit_body(node.body)
        end
        @generator.leave_tag(name, empty: node.body.all?(SlimCommentNode))
        yield
      end

      def autoclose?(name)
        (@options[:format].to_s == 'xml' && !@options[:pretty]) || @options.fetch(:autoclose, VOID_ELEMENTS).include?(name)
      end

      def with_spaces(markers)
        @generator.content(' ') if markers.include?('<')
        yield
        @generator.content(' ') if markers.include?('>')
      end

      def inline_output(node)
        first = node.body.first
        first if first.is_a?(OutputNode) && first.location.start_line == node.location.end_line
      end

      def visit_text(node)
        markers = text_markers(node)
        with_spaces(node.operator == "'" ? "#{markers}>" : markers) do
          render_text(node, markers)
        end
      end

      def text_markers(node)
        return '' unless node.operator_location&.end_byte_offset == node.content_location.start_byte_offset

        node.content_location.slice[/\A[<>]{1,2}(?= |\r|$)/].to_s
      end

      def render_text(node, markers)
        indent = TextIndent.new(node, markers, @options.fetch(:tabsize, 4))
        parts = node.is_a?(InterpolatedTextNode) ? node.body : [node]
        translation = Translation.new(@options, @generator) if @options[:tr]
        parts.each do |part|
          if part.is_a?(InterpolationNode)
            translation ? translation.interpolate(expression_for(part), part.escape?) : visit(part)
          else
            text = unescape_interpolation(indent.normalize(part.content_location.slice))
            text = @smart_text.escape(node, text) if @smart_text
            translation ? translation.text(text) : @generator.content(text)
          end
        end
        translation&.emit
      end
    end
  end
end
