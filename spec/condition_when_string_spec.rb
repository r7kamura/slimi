# frozen_string_literal: true

require 'slim'
require 'temple'
require_relative 'support/slim_examples'

RSpec.describe 'Slim' do
  slimi_template = Temple::Templates::Tilt(Slimi::Engine)
  slim_template = Temple::Templates::Tilt(Slim::Engine)
  markdown = File.read(File.expand_path('../docs/slim_condition_when_string.md', __dir__), encoding: 'UTF-8', universal_newline: true)
  examples = SlimExamples.new(markdown).read

  it 'reads the original example and the four when-string examples' do
    expect(examples.size).to eq(5)
  end

  examples.each do |title, blocks|
    context title.sub('slim_specification.md', 'slim_condition_when_string.md') do
      let(:slim) do
        blocks.fetch('Slim')
      end

      let(:locals) do
        blocks.fetch('Local variables')
      end

      let(:expected_html) do
        blocks.fetch('HTML').delete_suffix("\n")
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

      it 'keeps the when string in the condition and the following body whitespace' do
        html = slimi_template.new { slim }.render(Object.new, locals)
        expect(html.bytes).to eq(expected_html.bytes)
        expect(html).not_to include('when')
        if slim.include?("| world\n")
          expect(html).to eq('Helloworld')
        elsif slim.include?("- unless 'when' == 'when'")
          expect(html).to eq('Hello<footer>Next</footer>')
          expect(html).not_to include('world')
        elsif locals[:show_first] == false
          expect(html).to eq(' world<footer>Next</footer>')
          expect(html).to start_with(' ')
        elsif slim.include?('footer Next')
          expect(html).to eq('Hello world<footer>Next</footer>')
        else
          expect(html).to eq('Hello world')
        end
      end
    end
  end
end
