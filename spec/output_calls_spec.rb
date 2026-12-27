# frozen_string_literal: true

require 'slim'
require 'temple'
require_relative 'support/slim_examples'

class OutputCallScope
  def hello_world(text = 'Hello World from @env', opts = {})
    text += (opts.to_a * ' ') if opts.any?
    if block_given?
      "#{text} #{yield} #{text}"
    else
      text
    end
  end

  def shout(text = 'Hello', opts = {})
    text += (opts.to_a * ' ') if opts.any?
    text
  end
end

RSpec.describe 'Output calls', type: :feature do
  slimi_template = Temple::Templates::Tilt(Slimi::Engine)
  slim_template = Temple::Templates::Tilt(Slim::Engine)
  markdown = File.read(File.expand_path('../docs/slim_output_calls.md', __dir__), encoding: 'UTF-8', universal_newline: true)
  examples = SlimExamples.new(markdown).read

  it 'reads the five original examples and the seven independent examples' do
    expect(examples.size).to eq(12)
  end

  examples.each do |title, blocks|
    context title.sub('slim_specification.md', 'slim_output_calls.md') do
      let(:slim) do
        blocks.fetch('Slim')
      end

      let(:locals) do
        blocks.fetch('Local variables')
      end

      let(:expected_html) do
        blocks.fetch('HTML').delete_suffix("\n")
      end

      it 'renders the expected HTML with Slimi' do
        html = slimi_template.new { slim }.render(OutputCallScope.new, locals)
        expect(html.bytes).to eq(expected_html.bytes)
      end

      it 'matches Slim 5.2.2 byte for byte' do
        slimi_html = slimi_template.new { slim }.render(OutputCallScope.new, locals)
        slim_html = slim_template.new { slim }.render(OutputCallScope.new, locals)
        expect(slimi_html.bytes).to eq(slim_html.bytes)
        expect(slim_html.bytes).to eq(expected_html.bytes)
      end
    end
  end
end
