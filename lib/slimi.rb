# frozen_string_literal: true

require_relative 'slimi/version'

module Slimi
  autoload :Cli, 'slimi/cli'
  autoload :CommentNode, 'slimi/syntax'
  autoload :ControlNode, 'slimi/syntax'
  autoload :Diagnostic, 'slimi/syntax'
  autoload :Document, 'slimi/syntax'
  autoload :Engine, 'slimi/engine'
  autoload :ErbConverter, 'slimi/erb_converter'
  autoload :Errors, 'slimi/errors'
  autoload :Filters, 'slimi/filters'
  autoload :InterpolationNode, 'slimi/syntax'
  autoload :Location, 'slimi/syntax'
  autoload :Node, 'slimi/syntax'
  autoload :OutputNode, 'slimi/syntax'
  autoload :ParseResult, 'slimi/syntax'
  autoload :Parser, 'slimi/parser'
  autoload :RailsTemplateHandler, 'slimi/rails_template_handler'
  autoload :Range, 'slimi/range'
  autoload :RubyNode, 'slimi/syntax'
  autoload :TagNode, 'slimi/syntax'
  autoload :TextNode, 'slimi/syntax'
  autoload :TreeParser, 'slimi/tree_parser'

  def self.parse(source)
    TreeParser.new.parse(source)
  end
end

require_relative 'slimi/railtie' if defined?(Rails)
