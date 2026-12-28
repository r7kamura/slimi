# frozen_string_literal: true

require 'json'
require ARGV.fetch(0)

URL = '/posts?a=1&b=2'
TITLE = %q(A & <B> "C" 'D')
LOCALS = {
  attributes: { class: 'card', href: URL, title: TITLE },
  posts: ['One', 'Two & three', '<Four>'],
  title: TITLE,
  url: URL
}.freeze

def renderer(code)
  object = Object.new
  object.instance_eval(["def call(#{LOCALS.keys.join(', ')})", code, 'end'].join("\n"), __FILE__, __LINE__)
  values = LOCALS.values
  -> { object.call(*values) }
end

def sample(count, operation)
  allocated = GC.stat(:total_allocated_objects)
  start = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  count.times { operation.call }
  elapsed = Process.clock_gettime(Process::CLOCK_MONOTONIC) - start
  [(elapsed * 1_000_000 / count).round(4), (GC.stat(:total_allocated_objects) - allocated).fdiv(count).round(2)]
end

def measure(count, operation)
  sample(count, operation)
  times, allocations = Array.new(5) { sample(count, operation) }.transpose
  [times.sort[2], times.min, times.max, allocations.sort[2]]
end

def parse_operation(engine, source)
  return -> { engine::Parser.new.call(source) } unless engine.respond_to?(:parse)

  -> { engine.parse(source) }
end

def compare(engine, source)
  parse = parse_operation(engine, source)
  compile = engine.respond_to?(:compile) ? -> { engine.compile(source) } : -> { engine::Engine.new.call(source) }
  parsed = parse.call
  abort parsed.errors.map(&:message).join("\n") if engine.respond_to?(:parse) && !parsed.success?
  render = renderer(compile.call)
  result = { html: render.call }
  return result if ARGV.include?('--check')

  result.merge(parse: measure(500, parse), compile: measure(100, compile), render: measure(50_000, render))
end

engine = ARGV.first == 'slim' ? Slim : Slimi
results = Dir[File.join(__dir__, 'templates/*.slim')].to_h do |path|
  [File.basename(path, '.slim'), compare(engine, File.read(path))]
end
puts JSON.generate(version: engine::VERSION, ruby: RUBY_DESCRIPTION, yjit: RubyVM::YJIT.enabled?, results:)
