# frozen_string_literal: true

require 'benchmark/ips'
require 'slim'
require 'slimi'

Dir[File.expand_path('templates/*.slim', __dir__)].each do |template_path|
  source = File.read(template_path)
  puts File.basename(template_path)

  Benchmark.ips do |x|
    x.report('slim') { Slim::Engine.new.call(source) }
    x.report('slimi') { Slimi.compile(source) }
    x.compare!
  end
end
