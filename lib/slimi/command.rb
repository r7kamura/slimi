# frozen_string_literal: true

require 'optparse'
require 'slimi'

module Slimi
  class Command
    def initialize(arguments)
      @arguments = arguments.dup
      @settings = {}
      @locals = {}
    end

    def run
      parser.parse!(@arguments)
      file = @arguments.shift unless @stdin
      source = file ? ::File.read(file) : $stdin.read
      result = convert(source, file)
      output = @arguments.shift
      output ? ::File.open(output, 'w') { |stream| stream.puts(result) } : $stdout.puts(result)
    rescue ::StandardError, ::ScriptError => e
      raise if @trace

      warn e.instance_of?(::RuntimeError) ? e.message : "#{e.class}: #{e.message}"
      abort '  Use --trace for backtrace.'
    end

    private

    def parser
      ::OptionParser.new do |flags|
        flags.banner = 'Usage: slimi [options] [input] [output]'
        flags.on('-c', '--compile', 'Compile to Ruby') { @compile = true }
        flags.on('-e', '--erb', 'Convert to ERB') { @erb = true }
        flags.on('-l', '--locals DATA', 'Set locals from JSON, YAML or a Ruby hash') { |data| @locals = locals(data) }
        flags.on('-o', '--option NAME=CODE', 'Set a template option') { |pair| apply_option(pair) }
        flags.on('-p', '--pretty', 'Indent HTML') { @settings[:pretty] = true }
        flags.on('-r', '--require LIBRARY', 'Load a Ruby library') { |library| require library.strip }
        flags.on('--rails', 'Compile for Action View') { @rails = true }
        flags.on('-s', '--stdin', 'Read from standard input') { @stdin = true }
        flags.on('--trace', 'Show the backtrace') { @trace = true }
        flags.on('-h', '--help', 'Show this message') do
          puts flags
          exit
        end
        flags.on('-v', '--version', 'Print version') do
          puts "Slimi #{VERSION}"
          exit
        end
      end
    end

    def locals(data)
      return eval(data) if data.match?(/\A\s*\{\s*\p{Word}+:/)

      require 'yaml'
      ::YAML.safe_load(data)
    end

    def apply_option(pair)
      name, code = pair.split('=', 2)
      @settings[name.delete_prefix(':').to_sym] = eval(code)
    end

    def convert(source, file)
      @settings[:file] = file || 'STDIN'
      return ErbConverter.new(@settings).call(source) if @erb

      @settings.merge!(buffer: '@output_buffer', disable_capture: true, rails: true, streaming: true) if @rails
      return Engine.new(@settings).call(source) if @compile || @rails

      Template.new(file, @settings) { source }.render(nil, @locals)
    end
  end
end
