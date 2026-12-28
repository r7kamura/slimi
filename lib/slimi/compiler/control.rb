# frozen_string_literal: true

module Slimi
  class Compiler
    module Control
      private

      def visit_control(nodes, index)
        node = nodes[index]
        return visit_condition(nodes, index) if node.ruby_source.match?(/\A(?:if|unless)\b/)

        unsupported(node, 'control statement') unless node.body.empty? && local_assignment?(node.ruby_source)
        @generator.ruby(node.ruby_source)
        index + 1
      end

      def local_assignment?(source)
        case ::Ripper.sexp(source)
        in [:program, [[:assign, [:var_field, [:@ident, _, _]], [type, *]]]]
          !%i[assign massign mrhs_add_star mrhs_new_from_args opassign].include?(type)
        else
          false
        end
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
        @generator.ruby('end')
        index
      end

      def branch?(node, pattern)
        node.is_a?(ControlNode) && node.ruby_source.match?(pattern)
      end

      def visit_branch(node)
        @generator.ruby(node.ruby_source)
        visit_body(node.body)
      end

      def visit_output(node)
        unsupported(node, 'output block') unless node.body.empty?
        whitespace = node.whitespace_control_location&.slice
        unsupported(node, 'whitespace control') if whitespace && whitespace != '>'

        if node.escape?
          @generator.escaped(node.ruby_source)
        else
          @generator.raw(node.ruby_source)
        end
        yield if block_given?
        @generator.text(' ') if whitespace
      end
    end
  end
end
