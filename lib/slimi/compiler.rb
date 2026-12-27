# frozen_string_literal: true

require 'ripper'
require 'slimi'
require 'slimi/generator'
require 'slimi/template_error'
require 'slimi/unsupported_feature_error'

module Slimi
  class Compiler
    RESERVED_LOCAL_NAMES = %w[_slimi_attributes _slimi_buffer].freeze
    VOID_ELEMENTS = %w[area base br col embed hr img input keygen link menuitem meta param source track wbr].freeze

    def call(source, sort_attrs: true)
      raise ::ArgumentError, 'Expected template source' unless source.is_a?(::String)

      result = Slimi.parse(source)
      raise TemplateError, result.errors.first unless result.success?

      @sort_attrs = sort_attrs
      compile_document(result.document)
    end

    private

    def compile_document(document)
      @generator = Generator.new
      visit_body(document.body)
      @generator.finish
    end

    def visit_body(nodes)
      nodes = nodes.reject { |node| node.is_a?(SlimCommentNode) }
      index = 0
      while index < nodes.size
        node = nodes[index]
        if node.is_a?(ControlNode)
          index = visit_control(nodes, index)
        else
          visit(node)
          index += 1
        end
      end
    end

    def visit_control(nodes, index)
      node = nodes[index]
      return visit_condition(nodes, index) if node.ruby_source.match?(/\A(?:if|unless)\b/)

      unsupported(node, 'control statement') unless node.body.empty? && local_assignment?(node.ruby_source)
      @generator.code(node.ruby_source)
      index + 1
    end

    def local_assignment?(source)
      sexp = ::Ripper.sexp(source)
      case sexp
      in [:program, [[:assign, [:var_field, [:@ident, name, _]], [type, *]]]]
        !RESERVED_LOCAL_NAMES.include?(name) &&
          !%i[assign massign mrhs_add_star mrhs_new_from_args opassign].include?(type) &&
          !writes_reserved_local?(sexp)
      else
        false
      end
    end

    def writes_reserved_local?(node)
      return false unless node.is_a?(::Array)
      return true if reserved_local_write?(node)

      node.any? { |child| writes_reserved_local?(child) }
    end

    def reserved_local_write?(node)
      case node[0]
      when :assign, :opassign
        reserved_local_var_field?(node[1])
      when :for, :in, :massign
        reserved_local_in_targets?(node[1])
      when :rescue
        reserved_local_var_field?(node[2])
      else
        false
      end
    end

    def reserved_local_var_field?(node)
      (node in [:var_field, [:@ident, name, _]]) && RESERVED_LOCAL_NAMES.include?(name)
    end

    def reserved_local_in_targets?(node)
      return true if reserved_local_var_field?(node)
      return false unless node.is_a?(::Array)

      node.any? { |child| reserved_local_in_targets?(child) }
    end

    def visit_condition(nodes, index)
      node = nodes[index]
      visit_branch(node)
      index += 1
      if node.ruby_source.start_with?('if')
        while branch?(nodes[index], /\Aelsif\b/)
          visit_branch(nodes[index])
          index += 1
        end
      end
      if branch?(nodes[index], /\Aelse\s*\z/)
        visit_branch(nodes[index])
        index += 1
      end
      @generator.code('end')
      index
    end

    def branch?(node, pattern)
      node.is_a?(ControlNode) && node.ruby_source.match?(pattern)
    end

    def visit_branch(node)
      @generator.code(node.ruby_source)
      visit_body(node.body)
    end

    def visit(node)
      case node
      when TagNode then visit_tag(node)
      when InterpolatedTextNode, TextNode then visit_text(node)
      when OutputNode then visit_output(node)
      when InterpolationNode
        unsupported(node, 'unescaped output') unless node.escape?
        @generator.escaped(node.ruby_source)
      else unsupported(node, node.class.name)
      end
    end

    def visit_output(node)
      unsupported(node, 'output block') unless node.body.empty?
      unsupported(node, 'whitespace control') if node.whitespace_control_location

      if node.escape?
        @generator.escaped(node.ruby_source)
      else
        @generator.raw(node.ruby_source)
      end
    end

    def visit_tag(node)
      whitespace = node.whitespace_control_location&.slice
      unsupported(node, 'whitespace control') if whitespace && whitespace != '<>'

      @generator.text(' ') if whitespace
      @generator.text("<#{node.name}")
      visit_attributes(node.attributes)
      visit_tag_body(node)
      @generator.text(' ') if whitespace
    end

    def visit_tag_body(node)
      if node.self_closing? || (node.body.empty? && VOID_ELEMENTS.include?(node.name))
        @generator.text(' />')
      else
        @generator.text('>')
        visit_body(node.body)
        @generator.text("</#{node.name}>")
      end
    end

    def visit_attributes(attributes)
      return if attributes.empty?

      attributes.each { |attribute| unsupported(attribute, 'splat') if attribute.is_a?(SplatNode) }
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
      else @generator.literal_attribute(name, '')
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

    def unsupported(node, feature)
      raise UnsupportedFeatureError.new(node, feature)
    end
  end
end
