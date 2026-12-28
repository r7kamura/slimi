# frozen_string_literal: true

require 'open3'
require 'tmpdir'
require 'slimi/command'

RSpec.describe Slimi::Command do
  def run_command(*args, input: '')
    Open3.capture3(RbConfig.ruby, File.expand_path('../../exe/slimi', __dir__), *args, stdin_data: input)
  end

  it 'accepts locals on standard input and writes to a file' do
    Dir.mktmpdir do |directory|
      file = File.join(directory, 'output')
      output, errors, status = run_command('--locals', '{"name":"A&B"}', '--stdin', file, input: 'p= name')
      expect(status).to be_success, errors
      expect(output).to be_empty
      expect(File.read(file)).to eq("<p>A&amp;B</p>\n")
    end
  end

  it 'compiles an input file into executable Ruby' do
    Dir.mktmpdir do |directory|
      file = File.join(directory, 'input.slim')
      File.write(file, 'p Hello')
      output, errors, status = run_command('--compile', file)
      expect(status).to be_success, errors
      expect(eval(output)).to eq('<p>Hello</p>')
    end
  end

  it 'returns failure and explains how to get a trace' do
    output, errors, status = run_command('--stdin', input: '- raise NotImplementedError')
    expect(status).not_to be_success
    expect(output).to be_empty
    expect(errors).to include('NotImplementedError', 'Use --trace')
  end

  it 'reports the template line for script errors in a trace' do
    output, errors, status = run_command('--trace', '--stdin', input: '- raise NotImplementedError')
    expect(status).not_to be_success
    expect(output).to be_empty
    expect(errors).to start_with('(__TEMPLATE__):1:')
    expect(errors).to include('NotImplementedError', 'exe/slimi')
  end

  it 'identifies the installed executable and version' do
    output, errors, status = run_command('--version')
    expect(status).to be_success, errors
    expect(output).to eq("Slimi #{Slimi::VERSION}\n")
  end

  it 'executes Rails output with an Action View buffer' do
    require 'action_view'
    output, errors, status = run_command('--rails', '--stdin', input: 'p Hello #{name}!')
    expect(status).to be_success, errors
    context = binding
    context.local_variable_set(:name, 'A<&')
    context.local_variable_set(:output_buffer, ActionView::OutputBuffer.new)
    expect(context.eval(output).to_s.b).to eq('<p>Hello A&lt;&amp;!</p>'.b)
  end
end
