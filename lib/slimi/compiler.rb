# frozen_string_literal: true

require 'ripper'
require 'temple/exceptions'
require 'slimi'
require 'slimi/compiler/control'
require 'slimi/compiler/markup'
require 'slimi/compiler/tags'
require 'slimi/generator'
require 'slimi/partial'
require 'slimi/smart_text'
require 'slimi/template_error'
require 'slimi/unsupported_feature_error'

module Slimi
  class Compiler
    include Control
    include Markup
    include Tags

    PARSER_OPTIONS = %i[attr_list_delims code_attr_delims default_tag file filename implicit_text shortcut smart_text splat_prefix].freeze
    VOID_ELEMENTS = %w[area base br col embed hr img input keygen link menuitem meta param source track wbr].freeze

    def initialize(options = {}, generator_class: Generator)
      @options = options
      @smart_text = SmartText.new(options) if options[:smart_text]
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
      @generator.generate(source) do
        initialize_dictionary if @options[:logic_less]
        visit_body(document.body)
      end
    end

    def initialize_dictionary
      access = ::Kernel.Array(@options.fetch(:dictionary_access, Dictionary::ACCESS)).flatten.compact
      raise ::ArgumentError, 'Invalid dictionary access' if access.empty? || !(access - Dictionary::ACCESS).empty?

      @dictionary = @generator.dictionary_name
      @generator.ruby("#{@dictionary} = ::Slimi::Dictionary.new(#{@options.fetch(:dictionary, 'self')}, #{access.inspect})")
    end

    def expression_for(node)
      source = node.ruby_source
      return source unless @options[:logic_less] && source != 'yield'
      return "#{@dictionary}.to_s" if source == 'self'

      "#{@dictionary}.lookup(#{source.to_sym.inspect})"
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
        elsif @smart_text && (node.is_a?(TextNode) || node.is_a?(InterpolatedTextNode))
          @smart_text.surround(nodes, index, @generator) { visit(node) }
          index += 1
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
        node.escape? ? @generator.escaped(expression_for(node)) : @generator.raw(expression_for(node))
      else unsupported(node, node.class.name)
      end
    end

    def unsupported(node, feature)
      raise UnsupportedFeatureError.new(node, feature)
    end
  end
end
