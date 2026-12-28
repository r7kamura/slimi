# frozen_string_literal: true

require_relative 'slimi/version'

module Slimi
  autoload :AttributeNode, 'slimi/attribute_node'
  autoload :Cli, 'slimi/cli'
  autoload :Compiler, 'slimi/compiler'
  autoload :ContainerNode, 'slimi/container_node'
  autoload :ControlNode, 'slimi/control_node'
  autoload :Diagnostic, 'slimi/diagnostic'
  autoload :Dictionary, 'slimi/dictionary'
  autoload :DoctypeNode, 'slimi/doctype_node'
  autoload :Document, 'slimi/document'
  autoload :Embedded, 'slimi/embedded'
  autoload :EmbeddedNode, 'slimi/embedded_node'
  autoload :EmbeddedRubyNode, 'slimi/embedded_ruby_node'
  autoload :Engine, 'slimi/engine'
  autoload :ErbConverter, 'slimi/erb_converter'
  autoload :Errors, 'slimi/errors'
  autoload :Generator, 'slimi/generator'
  autoload :HtmlCommentNode, 'slimi/html_comment_node'
  autoload :InterpolatedStringNode, 'slimi/interpolated_string_node'
  autoload :InterpolatedTextNode, 'slimi/interpolated_text_node'
  autoload :InterpolationNode, 'slimi/interpolation_node'
  autoload :InvalidAttributeNameError, 'slimi/errors'
  autoload :Location, 'slimi/location'
  autoload :Node, 'slimi/node'
  autoload :OutputNode, 'slimi/output_node'
  autoload :ParseResult, 'slimi/parse_result'
  autoload :Parser, 'slimi/parser'
  autoload :RailsTemplateHandler, 'slimi/rails_template_handler'
  autoload :Range, 'slimi/range'
  autoload :RubyExpressionNode, 'slimi/ruby_expression_node'
  autoload :RubyNode, 'slimi/ruby_node'
  autoload :RubyScanner, 'slimi/ruby_scanner'
  autoload :Scanner, 'slimi/scanner'
  autoload :ScriptNode, 'slimi/script_node'
  autoload :ShorthandAttributeNode, 'slimi/shorthand_attribute_node'
  autoload :SlimCommentNode, 'slimi/slim_comment_node'
  autoload :Source, 'slimi/source'
  autoload :SplatNode, 'slimi/splat_node'
  autoload :StringNode, 'slimi/string_node'
  autoload :TagNode, 'slimi/tag_node'
  autoload :Template, 'slimi/tilt'
  autoload :TemplateError, 'slimi/template_error'
  autoload :TextNode, 'slimi/text_node'

  def self.compile(source, **options)
    Compiler.new(options).call(source)
  end

  def self.parse(text, **)
    Parser.new(text, **).parse
  end
end

require_relative 'slimi/railtie' if defined?(Rails)
