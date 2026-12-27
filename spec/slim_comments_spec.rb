# frozen_string_literal: true

require 'slim'
require 'temple'
require_relative 'support/slim_examples'

RSpec.describe 'Slim' do
  slimi_template = Temple::Templates::Tilt(Slimi::Engine)
  slim_template = Temple::Templates::Tilt(Slim::Engine)
  markdown = File.read(File.expand_path('../docs/slim_comments.md', __dir__), encoding: 'UTF-8', universal_newline: true)
  examples = SlimExamples.new(markdown).read

  it 'reads the three comment examples' do
    expect(examples.size).to eq(3)
  end

  examples.each do |title, blocks|
    context title.sub('slim_specification.md', 'slim_comments.md') do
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

      it 'places the child and the following sibling according to the comment kind' do
        html = slimi_template.new { slim }.render(Object.new, locals)
        if slim.start_with?('/[')
          expect(html).to include('<!--[if IE]><strong>Old</strong><![endif]-->')
          expect(html).to end_with('--><p>After</p>')
        elsif slim.include?('/!')
          expect(html).to include("<!--Keep this\nem Hidden-->")
          expect(html).not_to include('<em>Hidden</em>')
          expect(html).to end_with('--><aside>After</aside>')
        else
          expect(html).not_to include('Hidden')
          expect(html).not_to include('<em>')
          expect(html).to eq('<h1>Title</h1><aside>After</aside>')
        end
      end
    end
  end
end
