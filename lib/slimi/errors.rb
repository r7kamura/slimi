# frozen_string_literal: true

module Slimi
  module Errors
    class BaseError < StandardError
    end

    class SlimSyntaxError < BaseError
      attr_reader :column, :error, :file, :line, :line_number
      alias lineno line_number

      # @param [Integer] column
      # @param [String] file_path
      # @param [String] line
      # @param [Integer] line_number
      def initialize(column:, file_path:, line:, line_number:, error: nil)
        super()
        @column = column
        @error = error || error_type
        @file = file_path
        @line = line
        @line_number = line_number
      end

      # @note Override.
      # @return [String]
      def to_s
        <<~TEXT
          #{error} at #{@file}:#{@line_number}:#{@column}
          #{@line.rstrip}
          #{' ' * @column}^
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

    class CompileError < BaseError
    end

    class RenderError < BaseError
    end

    class MultipleAttributesError < RenderError
    end
  end

  class InvalidAttributeNameError < Errors::RenderError
  end

  module Errors
    InvalidAttributeNameError = Slimi::InvalidAttributeNameError
  end
end
