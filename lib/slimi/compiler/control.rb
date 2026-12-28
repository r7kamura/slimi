# frozen_string_literal: true

module Slimi
  class Compiler
    module Control
      BLOCK_END = /\bdo\s*(?:\|[^|]*\|\s*)?\z/
      CONDITIONAL = /\A(?:if|unless)\b/
      CONTINUATION = /\A(?:else|elsif|end|ensure|in|rescue|when)\b/

      private

      def visit_control(nodes, index)
        node = nodes[index]
        @generator.source_location = node.content_location
        source = node.ruby_source
        if @options[:logic_less]
          name = source.sub(/\A!\s*/, '')
          @generator.ruby("#{@dictionary}.section(#{name.to_sym.inspect}, #{name != source}) do")
          visit_body(node.body)
          @generator.ruby('end')
          return index + 1
        end
        unsupported(node, 'control statement') if CONTINUATION.match?(source)

        case source
        when /\Acase\b/
          index = visit_case(nodes, index)
        when CONDITIONAL, /\Abegin\b/
          visit_branch(node)
          index = visit_continuations(nodes, index + 1, source)
        when BLOCK_END, /\A(?:for|until|while)\b/
          visit_branch(node)
          index += 1
        else
          return visit_statement(node, index)
        end
        @generator.ruby('end')
        index
      end

      def visit_statement(node, index)
        source = node.ruby_source
        if visible_nodes(node.body).empty?
          unsupported(node, 'control statement') unless statement?(source)
          @generator.ruby(source)
        else
          unsupported(node, 'control statement') unless ::Ripper.sexp("#{source} do\nend")
          @generator.ruby("#{source} do")
          visit_body(node.body)
          @generator.ruby('end')
        end
        index + 1
      end

      def statement?(source)
        return true if source.start_with?('#') || source.match?(/\A(?:break|next|redo|retry)\b/)

        case ::Ripper.sexp(source)
        in [:program, [statement]]
          supported_statement?(statement)
        else
          false
        end
      end

      def supported_statement?(statement)
        case statement
        in [:if_mod | :unless_mod, _, body]
          supported_statement?(body)
        in [:binary, _, :<<, _]
          true
        in [:assign, target, [:assign, *] => assignment]
          assignable?(target) && supported_statement?(assignment)
        in [:assign, target, [type, *]] if assignable?(target)
          !%i[massign mrhs_add_star mrhs_new_from_args opassign].include?(type)
        in [:opassign, target, [:@op, '&&=' | '+=' | '||=', _], _]
          variable_target?(target)
        in [:massign, targets, _]
          targets.all? { |target| variable_target?(target) }
        in [type, *]
          %i[call command command_call method_add_arg method_add_block return return0 vcall].include?(type)
        else
          false
        end
      end

      def assignable?(target)
        variable_target?(target) || target.first == :field
      end

      def variable_target?(target)
        target in [:var_field, [:@ident | :@ivar, _, _]]
      end

      def visit_case(nodes, index)
        node = nodes[index]
        if node.ruby_source.include?('when') && ::Ripper.sexp("#{node.ruby_source}\nend")
          visit_branch(node)
          return visit_else(nodes, visit_matching(nodes, index + 1, /\Awhen\b/))
        end

        @generator.ruby(node.ruby_source)
        branches = visible_nodes(node.body)
        return visit_case_branches(nodes, index + 1, node) if branches.empty?

        following = visit_case_branches(branches, 0, node)
        unsupported(branches[following], 'control statement') if following < branches.size
        index + 1
      end

      def visit_case_branches(nodes, index, node)
        pattern = branch?(nodes[index], /\Ain\b/) ? /\Ain\b/ : /\Awhen\b/
        unsupported(node, 'control statement') unless branch?(nodes[index], pattern)
        index = visit_matching(nodes, index, pattern)
        visit_else(nodes, index)
      end

      def visit_continuations(nodes, index, source)
        if source.start_with?('begin')
          index = visit_matching(nodes, index, /\Arescue\b/)
          index = visit_else(nodes, index)
          return visit_matching(nodes, index, /\Aensure\b/)
        end

        index = visit_matching(nodes, index, /\Aelsif\b/) if source.start_with?('if')
        visit_else(nodes, index)
      end

      def visit_else(nodes, index)
        return index unless branch?(nodes[index], /\Aelse\b/)

        visit_branch(nodes[index])
        index + 1
      end

      def visit_matching(nodes, index, pattern)
        while branch?(nodes[index], pattern)
          visit_branch(nodes[index])
          index += 1
        end
        index
      end

      def branch?(node, pattern)
        node.is_a?(ControlNode) && node.ruby_source.match?(pattern)
      end

      def visit_branch(node)
        @generator.source_location = node.content_location
        @generator.ruby(node.ruby_source)
        visit_body(node.body)
      end

      def direct_conditional?(node)
        @options[:rails] && @options[:disable_capture] && CONDITIONAL.match?(node.ruby_source)
      end

      def visit_output(nodes, index)
        node = nodes[index]
        return visit_control(nodes, index) if !@options[:logic_less] && direct_conditional?(node)

        @generator.source_location = node.content_location
        expression = output_expression(node)
        if node.escape?
          @generator.escaped(expression)
        else
          @generator.raw(expression)
        end
        index + 1
      end

      def output_expression(node)
        source = node.ruby_source
        if @options[:logic_less]
          return expression_for(node) if visible_nodes(node.body).empty?

          source = "#{@dictionary}.invoke(#{source.to_sym.inspect}) do"
        end
        unless CONDITIONAL.match?(source) || BLOCK_END.match?(source)
          return source if visible_nodes(node.body).empty?

          source = "#{source} do"
        end
        @generator.output_block(source, node.location.start_byte_offset) { visit_body(node.body) }
      end
    end
  end
end
