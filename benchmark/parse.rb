# frozen_string_literal: true

require 'benchmark/ips'
require 'slim'
require 'slimi'

Dir[File.expand_path('templates/*.slim', __dir__)].each do |template_path|
  source = File.read(template_path)
  puts File.basename(template_path)

  Slim::Parser.new.call(source)
  result = Slimi.parse(source)
  raise "#{File.basename(template_path)}: #{result.errors.map(&:message).join(', ')}" unless result.success?

  Benchmark.ips do |x|
    x.report('slim') { Slim::Parser.new.call(source) }
    x.report('slimi') { Slimi.parse(source) }
    x.compare!
  end
end
