# frozen_string_literal: true

require 'ripper'

module Slimi
  class ControlCompiler
    BLOCK_END = /\bdo\s*(?:\|[^|]*\|\s*)?\z/
    CONDITIONAL = /\A(?:if|unless)\b/
    CONTINUATION = /\A(?:else|elsif|ensure|in|rescue|when)\b/

    def initialize(generator, options, dictionary:, expression:, &body)
      @generator = generator
      @options = options
      @dictionary = dictionary
      @expression = expression
      @body = body
    end

    def visit_control(nodes, index)
      node = nodes[index]
      @generator.source_node = node
      source = node.ruby_source
      if @options[:logic_less]
        name = source.sub(/\A!\s*/, '')
        @generator.ruby("#{@dictionary}.section(#{name.to_sym.inspect}, #{name != source}) do")
        @body.call(node.body)
        @generator.ruby('end')
        return index + 1
      end
      raise ::Temple::FilterError, 'Explicit end statements are forbidden' if source.match?(/\Aend\b/)

      case source
      when /\Acase\b/
        index = visit_case(nodes, index)
      when CONDITIONAL, /\Abegin\b/
        visit_branch(node)
        index = visit_continuations(nodes, index + 1, source)
      when CONTINUATION
        @generator.ruby("; #{source}")
        @body.call(node.body)
        index += 1
      when BLOCK_END, /\A(?:for|until|while)\b/
        visit_branch(node)
        index += 1
      else
        return visit_statement(node, index)
      end
      @generator.ruby('end')
      index
    end

    def visit_output(nodes, index)
      node = nodes[index]
      return visit_control(nodes, index) if !@options[:logic_less] && direct_conditional?(node)

      @generator.source_node = node
      expression = output_expression(node)
      if node.escape?
        @generator.escaped(expression)
      else
        @generator.raw(expression)
      end
      index + 1
    end

    private

    def visit_statement(node, index)
      source = node.ruby_source
      if node.body.all?(SlimCommentNode)
        @generator.ruby(source)
      else
        @generator.ruby("#{source} do")
        @body.call(node.body)
        @generator.ruby('end')
      end
      index + 1
    end

    def visit_case(nodes, index)
      node = nodes[index]
      if node.ruby_source.include?('when') && ::Ripper.sexp("#{node.ruby_source}\nend")
        visit_branch(node)
        return visit_else(nodes, visit_matching(nodes, index + 1, /\Awhen\b/))
      end

      @generator.ruby(node.ruby_source)
      branches = node.body.reject { |child| child.is_a?(SlimCommentNode) }
      return visit_case_branches(nodes, index + 1) if branches.empty?

      following = visit_case_branches(branches, 0)
      raise UnsupportedFeatureError.new(branches[following], 'control statement') if following < branches.size

      index + 1
    end

    def visit_case_branches(nodes, index)
      pattern = branch?(nodes[index], /\Ain\b/) ? /\Ain\b/ : /\Awhen\b/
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
      @generator.source_node = node
      @generator.ruby(node.ruby_source)
      @body.call(node.body)
    end

    def direct_conditional?(node)
      @options[:rails] && @options[:disable_capture] && CONDITIONAL.match?(node.ruby_source)
    end

    def output_expression(node)
      source = node.ruby_source
      if @options[:logic_less]
        return @expression.call(node) if node.body.all?(SlimCommentNode)

        source = "#{@dictionary}.invoke(#{source.to_sym.inspect}) do"
      end
      unless CONDITIONAL.match?(source) || BLOCK_END.match?(source)
        return source if node.body.all?(SlimCommentNode)

        raise ::Temple::InvalidExpression, source if source.match?(/\A(?:begin|case|else|elsif|ensure|in|rescue|when)\b/)

        source = "#{source} do"
      end
      @generator.output_block(source, node.location.start_byte_offset) { @body.call(node.body) }
    end
  end
end
