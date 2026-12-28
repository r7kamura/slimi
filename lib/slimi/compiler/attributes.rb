# frozen_string_literal: true

module Slimi
  class Compiler
    module Attributes
      private

      def visit_attributes(attributes)
        return if attributes.empty?
        return visit_splat_attributes(attributes) if attributes.any?(SplatNode)

        groups = attributes.group_by(&:name)
        if collect_attributes?(groups)
          @generator.collect_attributes(sort_attrs: @sort_attrs) do
            groups.each { |name, values| visit_attribute(name, values) }
          end
          return
        end

        names = @sort_attrs ? groups.keys.sort : groups.keys
        names.each { |name| visit_attribute(name, groups.fetch(name)) }
      end

      def collect_attributes?(groups)
        return true if @options[:pretty] || @options.fetch(:attr_quote, '"') != '"'

        %w[aria data].any? { |key| groups[key]&.first&.value.is_a?(RubyExpressionNode) }
      end

      def visit_splat_attributes(attributes)
        @generator.collect_splat_attributes(sort_attrs: @sort_attrs) do
          attributes.each { |attribute| visit_splat_attribute(attribute) }
        end
      end

      def visit_splat_attribute(attribute)
        case attribute
        when SplatNode then @generator.splat_attributes(expression_for(attribute))
        when ShorthandAttributeNode then @generator.splat_static_attribute(attribute.name, attribute.value)
        when AttributeNode then visit_splat_regular_attribute(attribute)
        else unsupported(attribute, attribute.class.name)
        end
      end

      def visit_splat_regular_attribute(attribute)
        value = attribute.value
        case value
        when InterpolatedStringNode then @generator.splat_interpolated_attribute(attribute.name, string_expression(attribute))
        when StringNode then @generator.splat_static_attribute(attribute.name, attribute_text(value), escape: attribute.escape?)
        when RubyExpressionNode then @generator.splat_code_attribute(attribute.name, attribute.escape?, expression_for(value))
        else @generator.splat_code_attribute(attribute.name, false, 'true')
        end
      end

      def visit_attribute(name, attributes)
        if attributes.all?(ShorthandAttributeNode) && (name == 'class' || attributes.one?)
          @generator.literal_attribute(name, attributes.map(&:value).join(' '))
          return
        end

        if name == 'class' && !literal_class?(attributes)
          @generator.class_attribute(attributes.map { |attribute| class_expression(attribute) })
          return
        end

        if attributes.size > 1 && (separator = @options.dig(:merge_attrs, name))
          expressions = attributes.map { |attribute| class_expression(attribute) }
          @generator.dynamic_attribute(name, "[#{expressions.join(', ')}].reject(&:empty?).join(#{separator.dump})", escape: false)
          return
        end

        raise ::Temple::FilterError, "Multiple #{name} attributes specified" unless attributes.one?

        visit_attribute_value(name, attributes.first)
      end

      def literal_class?(attributes)
        attributes.one? && attributes.first.value.instance_of?(StringNode)
      end

      def class_expression(attribute)
        return @generator.escaped_static_value(attribute.value, true).dump if attribute.is_a?(ShorthandAttributeNode)

        case attribute.value
        when StringNode then string_expression(attribute)
        when RubyExpressionNode then @generator.class_expression(expression_for(attribute.value), attribute.escape?)
        else "''"
        end
      end

      def visit_attribute_value(name, attribute)
        value = attribute.value
        case value
        when InterpolatedStringNode then @generator.dynamic_attribute(name, string_expression(attribute), escape: false)
        when StringNode then @generator.literal_attribute(name, attribute_text(value), escape: attribute.escape?)
        when RubyExpressionNode then @generator.dynamic_attribute(name, expression_for(value), escape: attribute.escape?)
        else @generator.literal_attribute(name, true)
        end
      end

      def string_expression(attribute)
        value = attribute.value
        parts = value.is_a?(InterpolatedStringNode) ? value.body : [value]
        parts.map do |part|
          if part.is_a?(InterpolationNode)
            @generator.string_expression(expression_for(part), part.escape?)
          else
            @generator.escaped_static_value(attribute_text(part), attribute.escape?).dump
          end
        end.join(' + ')
      end

      def attribute_text(node)
        unescape_interpolation(node.content_location.slice).gsub(/(\\)?(?:\r\n?|\n)[ \t]*/) { ::Regexp.last_match(1) ? ' ' : "\n" }
      end

      def unescape_interpolation(text)
        text.gsub('\#{', '#{')
      end
    end
  end
end
