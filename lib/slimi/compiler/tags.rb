# frozen_string_literal: true

module Slimi
  class Compiler
    module Tags
      private

      def visit_tag(node)
        whitespace = node.whitespace_control_location&.slice
        unsupported(node, 'whitespace control') if whitespace && whitespace != '<>'

        @generator.text(' ') if whitespace
        if node.implicit? && node.attributes.first.is_a?(SplatNode)
          visit_dynamic_tag(node)
        else
          @generator.text("<#{node.name}")
          visit_attributes(node.attributes)
          visit_tag_body(node) { @generator.text("</#{node.name}>") }
        end
        @generator.text(' ') if whitespace
      end

      def visit_dynamic_tag(node)
        name = @generator.open_dynamic_tag(node.name, sort_attrs: @sort_attrs) do
          node.attributes.each { |attribute| visit_splat_attribute(attribute) }
        end
        visit_tag_body(node) { @generator.close_dynamic_tag(name) }
        @generator.ruby('end')
      end

      def visit_tag_body(node, &)
        if node.self_closing? || (node.body.empty? && VOID_ELEMENTS.include?(node.name))
          @generator.text(@options[:format] == :html ? '>' : ' />')
          return
        end

        @generator.text('>')
        first = node.body.first
        if first.is_a?(OutputNode) && first.location.start_line == node.location.end_line
          visit_output(first, &)
        else
          visit_body(node.body)
          yield
        end
      end

      def visit_attributes(attributes)
        return if attributes.empty?
        return visit_splat_attributes(attributes) if attributes.any?(SplatNode)

        groups = attributes.group_by(&:name)
        if groups['data']&.first&.value.is_a?(RubyExpressionNode)
          @generator.collect_attributes(sort_attrs: @sort_attrs) do
            groups.each { |name, values| visit_attribute(name, values) }
          end
          return
        end

        names = @sort_attrs ? groups.keys.sort : groups.keys
        names.each { |name| visit_attribute(name, groups.fetch(name)) }
      end

      def visit_splat_attributes(attributes)
        @generator.collect_splat_attributes(sort_attrs: @sort_attrs) do
          attributes.each { |attribute| visit_splat_attribute(attribute) }
        end
      end

      def visit_splat_attribute(attribute)
        case attribute
        when SplatNode then @generator.splat_attributes(attribute.ruby_source)
        when ShorthandAttributeNode then @generator.splat_static_attribute(attribute.name, attribute.value)
        when AttributeNode then visit_splat_regular_attribute(attribute)
        else unsupported(attribute, attribute.class.name)
        end
      end

      def visit_splat_regular_attribute(attribute)
        value = attribute.value
        case value
        when InterpolatedStringNode then unsupported(value, 'attribute interpolation')
        when StringNode then @generator.splat_static_attribute(attribute.name, value.content_location.slice, escape: attribute.escape?)
        when RubyExpressionNode then @generator.splat_code_attribute(attribute.name, attribute.escape?, value.ruby_source)
        else @generator.splat_code_attribute(attribute.name, false, 'true')
        end
      end

      def visit_attribute(name, attributes)
        if attributes.all?(ShorthandAttributeNode) && (name == 'class' || attributes.one?)
          @generator.literal_attribute(name, attributes.map(&:value).join(' '))
          return
        end

        if name == 'class'
          @generator.class_attribute(attributes.map { |attribute| class_expression(attribute) })
          return
        end

        unsupported(attributes.last, 'duplicate attribute') unless attributes.one?
        unsupported(attributes.first, 'unescaped attribute') unless attributes.first.escape?
        visit_attribute_value(name, attributes.first.value)
      end

      def class_expression(attribute)
        return attribute.value.dump if attribute.is_a?(ShorthandAttributeNode)

        unsupported(attribute, 'unescaped attribute') unless attribute.escape?
        value = attribute.value
        case value
        when InterpolatedStringNode then unsupported(value, 'attribute interpolation')
        when StringNode then value.content_location.slice.dump
        when RubyExpressionNode then @generator.class_expression(value.ruby_source)
        else "''"
        end
      end

      def visit_attribute_value(name, value)
        case value
        when InterpolatedStringNode then unsupported(value, 'attribute interpolation')
        when StringNode then @generator.literal_attribute(name, value.content_location.slice)
        when RubyExpressionNode then @generator.dynamic_attribute(name, value.ruby_source)
        else @generator.literal_attribute(name, true)
        end
      end

      def visit_text(node)
        unsupported(node, 'multiline text') if node.content_location.slice.match?(/[\r\n]/)

        if node.is_a?(InterpolatedTextNode)
          visit_body(node.body)
        else
          @generator.text(node.content_location.slice.gsub('\#{', '#{'))
        end
        @generator.text(' ') if node.operator == "'"
      end
    end
  end
end
