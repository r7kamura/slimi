# frozen_string_literal: true

module Slimi
  class MarkdownOptions
    def call(options)
      raise Errors::CompileError, 'Expected a Hash for markdown options' unless options.is_a?(::Hash)

      @parents = {}.compare_by_identity
      literal(options)
    end

    private

    def literal(value)
      case value
      when ::Hash, ::Array then collection(value)
      when ::String then ::String.new(value).dump
      when ::Symbol then "#{value.to_s.dump}.to_sym"
      when ::Integer, true, false then value.to_s
      when nil then 'nil'
      when ::Regexp then regexp_literal(::Regexp.new(value))
      when ::Float then value.finite? ? value.to_s : unsupported(value)
      when ::Encoding then "::Encoding.find(#{value.name.dump})"
      else unsupported(value)
      end
    end

    def regexp_literal(pattern)
      "::Regexp.new(#{pattern.source.dump}, #{pattern.options})"
    end

    def collection(value)
      raise Errors::CompileError, 'Circular markdown option' if @parents[value]

      @parents[value] = true
      source = if value.is_a?(::Array)
                 "[#{::Array.new(value).map { |item| literal(item) }.join(', ')}]"
               else
                 "{#{{}.replace(value).map { |key, item| "#{literal(key)} => #{literal(item)}" }.join(', ')}}"
               end
      @parents.delete(value)
      source
    end

    def unsupported(value)
      raise Errors::CompileError, "Unsupported markdown option value of type #{value.class}"
    end
  end
end
