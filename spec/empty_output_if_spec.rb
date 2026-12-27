# frozen_string_literal: true

require 'slim'
require 'temple'
require_relative 'support/slim_examples'

RSpec.describe 'Slim' do
  slimi_template = Temple::Templates::Tilt(Slimi::Engine)
  slim_template = Temple::Templates::Tilt(Slim::Engine)
  markdown = File.read(File.expand_path('../docs/slim_empty_output_if.md', __dir__), encoding: 'UTF-8', universal_newline: true)
  examples = SlimExamples.new(markdown).read

  it 'reads the two empty-output-if examples' do
    expect(examples.size).to eq(2)
  end

  examples.each do |title, blocks|
    context title.sub('slim_specification.md', 'slim_empty_output_if.md') do
      let(:slim) do
        blocks.fetch('Slim')
      end

      let(:locals) do
        blocks.fetch('Local variables')
      end

      let(:expected_html) do
        blocks.fetch('HTML').delete_suffix("\n")
      end

      let(:empty_slim) do
        slim.delete_suffix("footer Next\n")
      end

      it 'renders the expected HTML' do
        html = slimi_template.new { slim }.render(Object.new, locals)
        expect(html.bytes).to eq(expected_html.bytes)
      end

      it 'matches Slim 5.2.2 byte for byte' do
        slimi_html = slimi_template.new { slim }.render(Object.new, locals)
        slim_html = slim_template.new { slim }.render(Object.new, locals)
        expect(slimi_html.bytes).to eq(slim_html.bytes)
        expect(slim_html.bytes).to eq(expected_html.bytes)
      end

      it 'renders an empty string when only the empty output if remains' do
        slimi_html = slimi_template.new { empty_slim }.render(Object.new, locals)
        slim_html = slim_template.new { empty_slim }.render(Object.new, locals)
        expect(slimi_html).to eq('')
        expect(slimi_html.bytesize).to eq(0)
        expect(slimi_html.bytes).to eq([])
        expect(slim_html.bytes).to eq([])
        expect(slimi_html.bytes).to eq(slim_html.bytes)
      end

      it 'keeps the following sibling and emits nothing else' do
        html = slimi_template.new { slim }.render(Object.new, locals)
        expect(html).to eq('<footer>Next</footer>')
        expect(html.bytesize).to eq('<footer>Next</footer>'.bytesize)
      end
    end
  end
end
