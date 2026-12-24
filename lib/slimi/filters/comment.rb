# frozen_string_literal: true

module Slimi
  module Filters
    # Remove `[:slimi, :comment, begin_, end_, text]`.
    class Comment < Base
      # @param [Array<Array>] expressions
      # @return [Array]
      def on_multi(*expressions)
        super(*expressions.reject { |expression| expression[0] == :slimi && expression[1] == :comment })
      end
    end
  end
end
