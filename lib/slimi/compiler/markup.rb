# frozen_string_literal: true

module Slimi
  class Compiler
    module Markup
      private

      def visible_nodes(nodes)
        nodes.reject { |node| node.is_a?(SlimCommentNode) }
      end

      def visit_markup(node)
        unsupported(node, node.class.name)
      end
    end
  end
end
