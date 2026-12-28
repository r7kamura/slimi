# frozen_string_literal: true

require 'temple'

module Slimi
  class AttributeMerger
    def initialize(separators)
      @separators = separators
    end

    def call(name, values)
      attributes = values.map { |value| [:html, :attr, name, [:static, value]] }
      merged = ::Temple::HTML::AttributeMerger.new(merge_attrs: @separators).on_html_attrs(*attributes)
      merged => [:html, :attrs, [:html, :attr, ^name, expression]]
      ::Temple::Filters::StaticMerger.new.call(expression) => [:static, value]
      value
    end
  end
end
