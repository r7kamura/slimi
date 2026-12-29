# frozen_string_literal: true

require 'cgi/escape'
require 'slimi'

module Slimi
  class AttributeRenderer
    MERGE_ATTRS = { 'class' => ' ' }.freeze

    module Helpers
      def escape(value, use_html_safe)
        text = value.to_s
        return text if use_html_safe && (html_safe?(text) || html_safe?(value))

        ::CGI.escapeHTML(text)
      end

      def html_safe?(value)
        value.respond_to?(:html_safe?) && value.html_safe?
      end

      def attribute(name, value, attr_quote: '"', escape: true, html: false, merge_attrs: MERGE_ATTRS, use_html_safe: false)
        if merge_attrs[name]
          value = value.to_s
          return '' if value.empty?
        else
          return '' unless value
          return " #{name}" if html && value.equal?(true)

          value = '' if value.equal?(true)
        end
        %( #{name}=#{attr_quote}#{escape ? escape(value, use_html_safe) : value}#{attr_quote})
      end

      def merged_value(values, separator)
        return values.first.to_s if values.one? && !values.first.is_a?(::Array)

        values.flatten.map(&:to_s).reject(&:empty?).join(separator)
      end
    end

    module Collection
      def initialize(attr_quote: '"', html: false, hyphen_underscore_attrs: false, merge_attrs: MERGE_ATTRS, use_html_safe: false)
        @attr_quote = attr_quote
        @html = html
        @hyphen_underscore_attrs = hyphen_underscore_attrs
        @use_html_safe = use_html_safe
        @merge_attrs = merge_attrs
        @attributes = {}
      end

      private

      def expand(name, value, escape)
        if value.is_a?(::Hash)
          value.each do |key, child|
            key = key.to_s.tr('_', '-') if @hyphen_underscore_attrs
            expand("#{name}-#{key}", child, escape)
          end
        else
          store_expanded(name, value, escape)
        end
      end
    end

    extend Helpers

    include Collection

    def add(name, value, escape:)
      if %w[aria data].include?(name) && value.is_a?(::Hash)
        expand(name, value, escape)
      else
        store(name, value, escape)
      end
    end

    def render(sort_attrs:)
      sort_attrs ? @attributes.sort.map(&:last).join : @attributes.values.join
    end

    private

    def store_expanded(name, value, escape)
      store(name, value.equal?(true) || value.to_s, escape)
    end

    def store(name, value, escape)
      rendered = AttributeRenderer.attribute(name, value, attr_quote: @attr_quote, escape:, html: @html, merge_attrs: @merge_attrs, use_html_safe: @use_html_safe)
      return if rendered.empty?

      raise Errors::InvalidAttributeNameError, "Invalid attribute name '#{name}' was rendered" if %r{[\s\0"'>/=]}.match?(name)
      raise Errors::MultipleAttributesError, "Multiple #{name} attributes specified" if @attributes.key?(name)

      @attributes[name] = rendered
    end

    class SplatAttributes
      include Collection

      HYPHEN_NAMES = %w[aria data].freeze
      INVALID_ATTRIBUTE_NAME_REGEXP = %r{[\s\0"'>/=]}

      def static(name, value)
        store(name, value)
      end

      def code(name, escape, value)
        if (separator = @merge_attrs[name])
          merge_attribute(name, escape, value, separator)
        elsif HYPHEN_NAMES.include?(name) && value.is_a?(::Hash)
          expand(name, value, escape)
        elsif value != false && !value.nil?
          store(name, rendered_code_value(escape, value))
        end
      end

      def splat(value)
        value.each { |name, child| code(name.to_s, true, child) }
      end

      def render(sort_attrs:)
        return @attributes.map { |name, value| render_attribute(name, value) }.join unless sort_attrs

        @attributes.keys.sort!.map! { |name| render_attribute(name, @attributes.fetch(name)) }.join
      end

      private

      def merge_attribute(name, escape, value, separator)
        value = value.is_a?(::Array) ? value.join(separator) : value.to_s
        store(name, escape_html(escape, value)) unless value.empty?
      end

      def store_expanded(name, value, escape)
        store(name, rendered_hyphen_value(escape, value))
      end

      def rendered_code_value(escape, value)
        value.equal?(true) || escape_html(escape, value.to_s)
      end

      def rendered_hyphen_value(escape, value)
        value.equal?(true) || escape_html(escape, value)
      end

      def store(name, value)
        raise Errors::InvalidAttributeNameError, "Invalid attribute name '#{name}' was rendered" if INVALID_ATTRIBUTE_NAME_REGEXP.match?(name)

        if @attributes.key?(name)
          raise "Multiple #{name} attributes specified" unless @merge_attrs[name]

          @attributes[name] = "#{@attributes[name]}#{@merge_attrs[name]}#{value}"
        else
          @attributes[name] = value
        end
      end

      def render_attribute(name, value)
        return " #{name}" if @html && value.equal?(true)

        %( #{name}=#{@attr_quote}#{value unless value.equal?(true)}#{@attr_quote})
      end

      def escape_html(escape, value)
        escape ? AttributeRenderer.escape(value, @use_html_safe) : value.to_s
      end
    end

    class DynamicTagAttributes < SplatAttributes
      def with_tag_name(default_tag)
        tag = @attributes.delete('tag').to_s
        yield(tag.empty? ? default_tag : tag)
      end
    end
  end
end
