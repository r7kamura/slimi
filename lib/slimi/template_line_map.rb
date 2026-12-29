# frozen_string_literal: true

module Slimi
  class TemplateLineMap
    def initialize(nodes)
      @nodes = nodes
    end

    def call(source, first_line)
      return {} if @nodes.empty?

      lines = {}
      offset = 0
      adjustment = first_line - 1
      source.each_line.with_index(first_line) do |ruby, number|
        if (node = @nodes[offset])
          record(lines, node, number, adjustment)
          adjustment += embedded_adjustment(node) if node.is_a?(EmbeddedNode)
        end
        offset += ruby.bytesize
      end
      lines
    end

    private

    def record(lines, node, number, adjustment)
      if node.is_a?(EmbeddedNode)
        start = node.location.start_line + 1
        content = node.body.first.content_location
      else
        content = node.content_location
        start = content.start_line
      end
      lines[number] = start + adjustment if content.start_byte_offset == content.end_byte_offset
      content.slice.each_line.with_index do |_, index|
        lines[number + index] = start + adjustment + index
      end
    end

    def embedded_adjustment(node)
      content = node.body.first.content_location
      body_lines = content.slice.lines.size
      next_line = following_line(content)
      node.location.start_line + body_lines + 2 - next_line
    end

    def following_line(content)
      text = content.source.text
      following = text.byteindex(/\S/, content.end_byte_offset) || text.bytesize
      content.end_line + text.byteslice(content.end_byte_offset...following).scan(/\r\n?|\n/).size
    end
  end
end
