# frozen_string_literal: true

module Slimi
  class Translation
    def initialize(options, generator)
      @function = options.fetch(:tr_fn, '_')
      @mode = options.fetch(:tr_mode, :dynamic)
      @generator = generator
      @text = +''
      @expressions = []
    end

    def text(value)
      @text << value
    end

    def interpolate(source, escape)
      @expressions << @generator.string_expression(source, escape)
      @text << "%#{@expressions.length}"
    end

    def emit
      case @mode
      when :dynamic then emit_dynamic
      when :static then emit_static
      else raise ::ArgumentError, "Invalid translator mode #{@mode.inspect}"
      end
    end

    private

    def emit_dynamic
      call = "#{@function}(#{@text.dump})"
      return @generator.raw(call) if @expressions.empty?

      @generator.raw("[#{@expressions.join(', ')}].then { |values| #{call}.gsub(/%(\\d+)/) { values[$1.to_i - 1] } }")
    end

    def translation_call
      "#{@function}(@text)"
    end

    def emit_static
      translated = binding.eval(translation_call, __FILE__, __LINE__)
      translated.split(/%(\d+)/).each_slice(2) do |fragment, index|
        @generator.content(fragment)
        @generator.raw(@expressions.fetch(index.to_i - 1)) if index
      end
    end
  end
end
