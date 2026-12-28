# frozen_string_literal: true

module Slimi
  class Dictionary
    ACCESS = %i[symbol string method instance_variable].freeze

    def initialize(value, access)
      @scopes = [value]
      @access = access
    end

    def section(name, inverted, &block)
      value = lookup(name)
      empty = !value || (value.respond_to?(:empty?) && value.empty?)
      if inverted
        yield if empty
      elsif !empty
        values = value.respond_to?(:each) && !value.respond_to?(:has_key?) ? value : [value]
        values.each { |item| within(item, &block) }
      end
    end

    def invoke(name, &block)
      lookup(name) do |*values|
        next yield if values.empty?

        values.map { |item| within(item, &block) }.join
      end
    end

    def lookup(name, &block)
      @scopes.reverse_each do |scope|
        @access.each do |type|
          case type
          when :method
            return scope.public_send(name, &block) if scope.respond_to?(name)

            next
          when :instance_variable
            next unless variable?(scope, "@#{name}")

            value = scope.instance_variable_get("@#{name}")
          else
            key = type == :symbol ? name : name.to_s
            next unless key_present?(scope, key)

            value = scope[key]
          end
          return block ? value.call(&block) : value
        end
      end
      nil
    end

    def to_s
      @scopes.last.to_s
    end

    private

    def key_present?(scope, key)
      return scope.key?(key) if scope.is_a?(::Hash)

      scope.respond_to?(:has_key?) && scope.method(:has_key?).call(key)
    end

    def variable?(scope, name)
      scope.instance_variable_defined?(name)
    rescue ::NameError
      false
    end

    def within(item)
      @scopes << item
      yield
    ensure
      @scopes.pop
    end
  end
end
