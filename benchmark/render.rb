# frozen_string_literal: true

require 'benchmark/ips'
require 'slim'
require 'slimi'

def renderer(code)
  object = Object.new
  object.instance_eval(['def call', code, 'end'].join("\n"), __FILE__, __LINE__)
  object
end

Dir[File.expand_path('templates/*.slim', __dir__)].each do |template_path|
  source = File.read(template_path)
  puts File.basename(template_path)

  slim = renderer(Slim::Engine.new.call(source))
  slimi = renderer(Slimi.compile(source))
  raise "#{File.basename(template_path)}: rendered output differs" unless slim.call.b == slimi.call.b

  Benchmark.ips do |x|
    x.report('slim') { slim.call }
    x.report('slimi') { slimi.call }
    x.compare!
  end
end
