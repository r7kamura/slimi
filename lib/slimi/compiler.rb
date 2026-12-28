# frozen_string_literal: true

require 'ripper'
require 'slimi'
require 'slimi/compiler/control'
require 'slimi/compiler/markup'
require 'slimi/compiler/tags'
require 'slimi/generator'
require 'slimi/template_error'
require 'slimi/unsupported_feature_error'

module Slimi
  class Compiler
    include Control
    include Markup
    include Tags

    PARSER_OPTIONS = %i[attr_list_delims code_attr_delims default_tag file filename shortcut splat_prefix].freeze
    VOID_ELEMENTS = %w[area base br col embed hr img input keygen link menuitem meta param source track wbr].freeze

    def initialize(options = {}, generator_class: Generator)
      @options = options
      @merge_attrs = options.fetch(:merge_attrs, Generator::MERGE_ATTRS)
      @generator_class = generator_class
    end

    def call(source, sort_attrs: @options.fetch(:sort_attrs, true))
      raise ::ArgumentError, 'Expected template source' unless source.is_a?(::String)

      result = Slimi.parse(source, **@options.slice(*PARSER_OPTIONS))
      raise TemplateError, result.errors.first unless result.success?

      @sort_attrs = sort_attrs
      compile_document(result.document, source)
    end

    private

    def compile_document(document, source)
      @generator = @generator_class.new(@options.merge(format: html_format, xml: @options[:format].to_s == 'xml'))
      @generator.generate(source) { visit_body(document.body) }
    end

    def visit_body(nodes)
      nodes = visible_nodes(nodes)
      index = 0
      while index < nodes.size
        node = nodes[index]
        if node.is_a?(ControlNode)
          index = visit_control(nodes, index)
        elsif node.is_a?(OutputNode)
          with_spaces(whitespace_markers(node)) do
            index = visit_output(nodes, index)
          end
        else
          visit(node)
          index += 1
        end
      end
    end

    def visit(node)
      case node
      when DoctypeNode, EmbeddedNode, HtmlCommentNode then visit_markup(node)
      when TagNode then visit_tag(node)
      when InterpolatedTextNode, TextNode then visit_text(node)
      when InterpolationNode
        node.escape? ? @generator.escaped(node.ruby_source) : @generator.raw(node.ruby_source)
      else unsupported(node, node.class.name)
      end
    end

    def unsupported(node, feature)
      raise UnsupportedFeatureError.new(node, feature)
    end
  end
end
