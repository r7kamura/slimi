# frozen_string_literal: true

require_relative 'slimi/version'

module Slimi
  autoload :AttributeCompiler, 'slimi/attribute_compiler'
  autoload :AttributeNode, 'slimi/attribute_node'
  autoload :AttributeParser, 'slimi/attribute_parser'
  autoload :AttributeRenderer, 'slimi/attribute_renderer'
  autoload :Compiler, 'slimi/compiler'
  autoload :ContainerNode, 'slimi/container_node'
  autoload :ControlCompiler, 'slimi/control_compiler'
  autoload :ControlNode, 'slimi/control_node'
  autoload :Diagnostic, 'slimi/diagnostic'
  autoload :Dictionary, 'slimi/dictionary'
  autoload :DoctypeNode, 'slimi/doctype_node'
  autoload :Document, 'slimi/document'
  autoload :EmbeddedNode, 'slimi/embedded_node'
  autoload :EmbeddedRenderer, 'slimi/embedded_renderer'
  autoload :EmbeddedRubyNode, 'slimi/embedded_ruby_node'
  autoload :Errors, 'slimi/errors'
  autoload :Generator, 'slimi/generator'
  autoload :HtmlCommentNode, 'slimi/html_comment_node'
  autoload :Indentation, 'slimi/indentation'
  autoload :InterpolatedStringNode, 'slimi/interpolated_string_node'
  autoload :InterpolatedTextNode, 'slimi/interpolated_text_node'
  autoload :InterpolationNode, 'slimi/interpolation_node'
  autoload :InvalidAttributeNameError, 'slimi/errors'
  autoload :Location, 'slimi/location'
  autoload :MarkdownOptions, 'slimi/markdown_options'
  autoload :MarkupCompiler, 'slimi/markup_compiler'
  autoload :Node, 'slimi/node'
  autoload :OutputNode, 'slimi/output_node'
  autoload :ParseResult, 'slimi/parse_result'
  autoload :Parser, 'slimi/parser'
  autoload :ParserHelpers, 'slimi/parser_helpers'
  autoload :Partial, 'slimi/partial'
  autoload :PrettyPrinter, 'slimi/pretty_printer'
  autoload :RailsOutput, 'slimi/rails_output'
  autoload :RailsTemplateHandler, 'slimi/rails_template_handler'
  autoload :RubyExpressionNode, 'slimi/ruby_expression_node'
  autoload :RubyNode, 'slimi/ruby_node'
  autoload :RubyScanner, 'slimi/ruby_scanner'
  autoload :Scanner, 'slimi/scanner'
  autoload :ScriptNode, 'slimi/script_node'
  autoload :ShorthandAttributeNode, 'slimi/shorthand_attribute_node'
  autoload :SlimCommentNode, 'slimi/slim_comment_node'
  autoload :SmartText, 'slimi/smart_text'
  autoload :Source, 'slimi/source'
  autoload :SplatNode, 'slimi/splat_node'
  autoload :StringNode, 'slimi/string_node'
  autoload :StringOutput, 'slimi/string_output'
  autoload :TagNode, 'slimi/tag_node'
  autoload :Template, 'slimi/tilt'
  autoload :TemplateCompilation, 'slimi/template_compilation'
  autoload :TemplateError, 'slimi/template_error'
  autoload :TemplateLineMap, 'slimi/template_line_map'
  autoload :TextIndent, 'slimi/text_indent'
  autoload :TextNode, 'slimi/text_node'
  autoload :Translation, 'slimi/translation'
  autoload :UnsupportedFeatureError, 'slimi/unsupported_feature_error'

  def self.compile(source, **options)
    Compiler.new(options).call(source)
  end

  def self.parse(text, **)
    Parser.new(text, **).parse
  end
end

require_relative 'slimi/railtie' if defined?(Rails::Railtie)
