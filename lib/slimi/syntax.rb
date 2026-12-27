# frozen_string_literal: true

module Slimi
  Diagnostic = Data.define(:message, :location)
  ParseResult = Data.define(:document, :diagnostics) do
    def success?
      diagnostics.empty?
    end
  end

  Location = Data.define(:source, :start_offset, :end_offset) do
    def slice
      source[start_offset...end_offset]
    end

    def start_byte
      source[0...start_offset].bytesize
    end

    def end_byte
      start_byte + slice.bytesize
    end
  end

  class Node
    attr_reader :location

    def initialize(location, children = [])
      @location = location
      @children = children
    end

    def slice
      location.slice
    end

    def each_child(&)
      @children.each(&)
    end

    def each_descendant(type: Node, &block)
      return enum_for(__method__, type:) unless block

      each_child do |child|
        yield child if child.is_a?(type)
        child.each_descendant(type:, &block)
      end
    end
  end

  class Document < Node; end
  class TagNode < Node; end
  class TextNode < Node; end
  class CommentNode < Node; end

  class RubyNode < Node
    attr_reader :content_location

    def initialize(location, content_location, children = [])
      super(location, children)
      @content_location = content_location
    end
  end

  class ControlNode < RubyNode; end
  class OutputNode < RubyNode; end
  class InterpolationNode < RubyNode; end
end
