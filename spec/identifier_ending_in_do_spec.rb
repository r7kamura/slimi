# frozen_string_literal: true

require 'slim'
require 'temple'
require_relative 'support/slim_examples'

RSpec.describe 'Slim' do
  slimi_template = Temple::Templates::Tilt(Slimi::Engine)
  slim_template = Temple::Templates::Tilt(Slim::Engine)
  markdown = File.read(File.expand_path('../docs/slim_identifier_ending_in_do.md', __dir__), encoding: 'UTF-8', universal_newline: true)
  examples = SlimExamples.new(markdown).read

  it 'reads the original example and the three identifier examples' do
    expect(examples.size).to eq(4)
  end

  examples.each do |title, blocks|
    context title.sub('slim_specification.md', 'slim_identifier_ending_in_do.md') do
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

      it 'keeps the identifier intact and the following sibling in place' do
        html = slimi_template.new { slim }.render(Object.new, locals)
        expect(html.bytes).to eq(expected_html.bytes)
        if slim.include?('appelido')
          expect(html).to eq('<p>10</p>')
        elsif slim.include?('credo')
          expect(html).to eq('<p>10</p><aside>After</aside>')
        elsif slim.include?('- lido')
          expect(html).to eq('<p>After</p>')
          expect(html).not_to include('kept')
        else
          expect(html).to eq('<section><p>7</p><span>After</span></section><footer>Next</footer>')
        end
      end
    end
  end
end
