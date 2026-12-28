# frozen_string_literal: true

require 'temple'

module Slim
  class InvalidAttributeNameError < StandardError
  end

  class Parser < ::Temple::Parser
    unless const_defined?(:SyntaxError, false)
      class SyntaxError < StandardError
        attr_reader :column, :error, :file, :line, :lineno

        def initialize(error, file, line, lineno, column)
          super(error)
          @column = column
          @error = error
          @file = file
          @line = line
          @lineno = lineno
        end
      end
    end
  end
end
