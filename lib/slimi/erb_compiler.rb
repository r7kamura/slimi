# frozen_string_literal: true

require 'slimi/compiler'

module Slimi
  class ErbCompiler < Compiler
    private

    def visit_body(nodes)
      if @parent_line
        @generator.newline unless nodes.first&.location&.start_line == @parent_line
        @parent_line = nil
      end
      super
    end

    def visit_tag_body(node, name = node.name, &)
      standalone = node.self_closing? || (node.body.empty? && VOID_ELEMENTS.include?(name))
      @parent_line = node.location.end_line unless standalone || inline_output(node)
      super
      @generator.newline if standalone || inline_text?(node)
    end

    def inline_text?(node)
      first = node.body.first
      (first.is_a?(TextNode) || first.is_a?(InterpolatedTextNode)) && first.location.start_line == node.location.end_line
    end

    def visit_text(node)
      super
      @generator.newline if node.operator
    end

    def visit_output(nodes, index)
      super.tap { @generator.newline if nodes[index].body.empty? }
    end

    def visit_doctype(node)
      super
      @generator.newline
    end

    def visit_verbatim_comment(node)
      super
      @generator.newline
    end

    def visit_conditional_comment(node)
      @parent_line = node.location.start_line
      super
    end

    def visit_wrapped_embedded(node)
      @generator.break_after_opening = !inline_embedded_body?(node)
      super
      @generator.newline
    end
  end
end
