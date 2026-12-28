# frozen_string_literal: true

require 'json'
require 'open3'

BASELINE = '50b82e92815c9f44f26e60c6c6c99d4ff70744ef'

def capture(*command)
  output, status = Open3.capture2(*command)
  abort "Failed: #{command.join(' ')}" unless status.success?
  output
end

def prepare_baseline
  path = 'tmp/baseline'
  capture('git', 'worktree', 'add', '--detach', path, BASELINE) unless File.exist?(path)
  return if capture('git', '-C', path, 'rev-parse', 'HEAD').strip == BASELINE &&
            capture('git', '-C', path, 'status', '--porcelain').empty?

  abort "Expected a clean checkout of #{BASELINE} in #{path}"
end

def measure(name, library, *options)
  warn "Running #{name}"
  data = JSON.parse(capture(RbConfig.ruby, *options, 'benchmark/measure.rb', library, *ARGV))
  puts "#{name} #{data['version']} #{data['ruby']} YJIT=#{data['yjit']}"
  data.fetch('results')
end

def report_and_match?(name, results)
  html = results.transform_values { |result| result.fetch('html') }
  puts "#{name} HTML #{html.values.uniq.one? ? 'match' : 'DIFFERENCE'}"
  html.each { |engine, value| puts "#{engine} #{value.inspect}" }
  %w[parse compile render].each do |phase|
    results.each do |engine, result|
      puts [name, phase, engine, *result[phase]].join("\t") if result.key?(phase)
    end
  end
  html.values.uniq.one?
end

prepare_baseline
puts "baseline #{BASELINE} working tree #{capture('git', 'rev-parse', 'HEAD').strip}"
engines = {
  slim: measure('slim', 'slim'),
  baseline: measure('baseline', 'slimi', '-Itmp/baseline/lib'),
  current: measure('current', 'slimi', '-Ilib')
}
puts 'template phase engine median_us min_us max_us median_objects' unless ARGV.include?('--check')
matches = engines.fetch(:slim).keys.map do |name|
  report_and_match?(name, engines.transform_values { |results| results.fetch(name) })
end
exit matches.all?
