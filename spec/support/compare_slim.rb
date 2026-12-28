# frozen_string_literal: true

require 'json'
require 'slim'
require 'slimi'
require_relative 'slim_cases'

module SlimComparison
  module_function

  def failure(error, phase)
    line = error.respond_to?(:lineno) ? error.lineno : nil
    line = error.line_number if error.respond_to?(:line_number)
    column = error.column if error.respond_to?(:column)
    location = error.is_a?(SyntaxError) ? error.message : error.backtrace.find { |frame| frame.match?(/\A(?:\(__TEMPLATE__\)|.+\.slim):\d+/) }
    file, number = location.to_s.match(/\A(.+?):(\d+)(?::|$)/)&.captures
    file = error.file if error.respond_to?(:file)
    { phase:, error: error.class.name, file:, line: line || number&.to_i, column:, message: error.message.lines.first }
  end

  def render(template, source, options, locals)
    scope = Object.new
    locals.each { |name, value| scope.define_singleton_method(name) { value } }
    settings = options.transform_values do |value|
      value.is_a?(Hash) || value.is_a?(Array) ? value.dup : value
    end
    instance = template.new(settings) { source.dup }
    { html: instance.render(scope, locals.dup) }
  rescue StandardError, ScriptError => e
    failure(e, instance ? :render : :prepare)
  end

  def compare(left, right)
    if left.key?(:html) && right.key?(:html)
      return left.fetch(:html).b == right.fetch(:html).b ? :equal : :bytes
    end

    return :outcome if left.key?(:html) || right.key?(:html)

    left.slice(:phase, :file, :line, :column) == right.slice(:phase, :file, :line, :column) ? :same_error : :exception
  end

  def run(example, options)
    arguments = [example.fetch(:source), options, example.fetch(:locals, {})]
    slim = render(Slim::Template, *arguments)
    slimi = render(Slimi::Template, *arguments)
    example.merge(options:, slim:, slimi:, result: compare(slim, slimi))
  end
end

if $PROGRAM_NAME == __FILE__
  SlimComparison::CASES.each do |example|
    [{}, { file: 'example.html.slim' }].each do |options|
      puts JSON.generate(SlimComparison.run(example, options))
    end
  end
end
