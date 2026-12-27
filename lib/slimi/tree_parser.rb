# frozen_string_literal: true

module Slimi
  class TreeParser < Parser
    def parse(source)
      @source = source.dup.freeze
      @tags = {}.compare_by_identity
      @interpolation = Filters::Interpolation.new
      tree = call(@source)
      ParseResult.new(Document.new(location(0, @source.length), nodes(tree)), [])
    rescue Errors::SlimSyntaxError => e
      offset = @scanner.charpos
      ParseResult.new(nil, [Diagnostic.new(e.message, location(offset, offset))])
    end

    private

    def parse_tag_inner
      start = @scanner.charpos
      siblings = @stacks.last
      index = siblings.length
      return false unless super

      tag = siblings.drop(index).find { |item| item.first(2) == %i[html tag] }
      @tags[tag] = location(start, @scanner.charpos)
      true
    end

    def location(start, finish)
      Location.new(@source, start, finish)
    end

    def nodes(expression)
      case expression
      in [:html, :tag, *]
        [TagNode.new(@tags.fetch(expression), children(expression))]
      in [:slimi, :position, start, finish, inner]
        [ruby_node(start, finish, inner)]
      in [:slimi, :interpolate, start, finish, value]
        [TextNode.new(location(start, finish), interpolations(start, finish, value))]
      in [:slimi, :comment, start, finish, _]
        [CommentNode.new(location(start - 1, finish))]
      in [:slimi, :embedded, 'ruby', *]
        []
      else
        children(expression)
      end
    end

    def children(expression)
      expression.grep(Array).flat_map { |child| nodes(child) }
    end

    def ruby_node(start, finish, inner)
      content = location(start, start + @source[start...finish].rstrip.length)
      case inner[1]
      when :control
        ControlNode.new(header(start, finish, /-[ \t]*\z/), content, children(inner))
      when :output
        OutputNode.new(header(start, finish, /(?<!=)==?[<>]*[ \t]*\z/), content, children(inner))
      else
        RubyNode.new(content, content)
      end
    end

    def header(start, finish, marker)
      location(@source[0...start].rindex(marker) || start, finish)
    end

    def interpolations(start, finish, value)
      @interpolation.on_slimi_interpolate(start, finish, value).filter_map do |item|
        next unless item.is_a?(Array) && item[1] == :position

        _, _, left, right, output = item
        width = output[2] ? 1 : 2
        InterpolationNode.new(location(left - width - 1, right + width), location(left, right))
      end
    end
  end
end
