# frozen_string_literal: true

module Slimi
  class Node
    attr_reader :location

    def initialize(location)
      @location = location
      freeze
    end

    def slice
      location.slice
    end

    def children
      each_child.to_a
    end

    def each_child(type: Node)
      return enum_for(__method__, type:) unless block_given?

      each_direct_node { |child| yield child if child.is_a?(type) }
      self
    end

    def each_descendant(type: Node, &block)
      return enum_for(__method__, type:) unless block

      each_direct_node do |child|
        yield child if child.is_a?(type)
        child.each_descendant(type:, &block)
      end
      self
    end

    private

    def each_direct_node; end
  end
end
