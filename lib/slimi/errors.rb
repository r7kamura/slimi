# frozen_string_literal: true

require_relative 'slim_errors'

module Slimi
  module Errors
    module BaseError
    end

    class SlimSyntaxError < ::Slim::Parser::SyntaxError
      include BaseError

      alias line_number lineno

      # @param [Integer] column
      # @param [String] file_path
      # @param [String] line
      # @param [Integer] line_number
      def initialize(column:, file_path:, line:, line_number:, error: nil)
        super(error || error_type, file_path, line, line_number, column)
      end

      # @note Override.
      # @return [String]
      def to_s
        <<~TEXT
          #{error} at #{file}:#{line_number}:#{column}
          #{line.rstrip}
          #{' ' * column}^
        TEXT
      end

      private

      # @return [String]
      def error_type
        self.class.to_s.split('::').last
      end
    end

    class AttributeClosingDelimiterNotFoundError < SlimSyntaxError
    end

    class InvalidEmptyAttributeError < SlimSyntaxError
    end

    class LineEndingNotFoundError < SlimSyntaxError
    end

    class MalformedIndentationError < SlimSyntaxError
    end

    class RubyAttributeClosingDelimiterNotFoundError < SlimSyntaxError
    end

    class UnexpectedEosError < SlimSyntaxError
    end

    class UnexpectedIndentationError < SlimSyntaxError
    end

    class UnexpectedTextAfterClosedTagError < SlimSyntaxError
    end

    class UnknownLineIndicatorError < SlimSyntaxError
    end

    module RenderError
      include BaseError
    end

    class MultipleAttributesError < StandardError
      include RenderError
    end
  end

  class InvalidAttributeNameError < ::Slim::InvalidAttributeNameError
    include Errors::RenderError
  end

  module Errors
    InvalidAttributeNameError = Slimi::InvalidAttributeNameError
  end
end
