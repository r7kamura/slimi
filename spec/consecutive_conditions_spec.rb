# frozen_string_literal: true

require 'slim'
require 'temple'
require_relative 'support/slim_examples'

class ConsecutiveConditionScope
  def show_first?(show)
    show
  end
end

RSpec.describe 'Slim' do
  slimi_template = Temple::Templates::Tilt(Slimi::Engine)
  slim_template = Temple::Templates::Tilt(Slim::Engine)
  markdown = File.read(File.expand_path('../docs/slim_consecutive_conditions.md', __dir__), encoding: 'UTF-8', universal_newline: true)
  examples = SlimExamples.new(markdown).read

  it 'reads the original example and the four consecutive-condition examples' do
    expect(examples.size).to eq(5)
  end

  examples.each do |title, blocks|
    context title.sub('slim_specification.md', 'slim_consecutive_conditions.md') do
      let(:slim) do
        blocks.fetch('Slim')
      end

      let(:locals) do
        blocks.fetch('Local variables')
      end

      let(:expected_html) do
        blocks.fetch('HTML').delete_suffix("\n")
      end

      let(:scope) do
        if slim.include?('show_first?')
          ConsecutiveConditionScope.new
        else
          Object.new
        end
      end

      it 'renders the expected HTML' do
        html = slimi_template.new { slim }.render(scope, locals)
        expect(html.bytes).to eq(expected_html.bytes)
      end

      it 'matches Slim 5.2.2 byte for byte' do
        slimi_html = slimi_template.new { slim }.render(scope, locals)
        slim_html = slim_template.new { slim }.render(scope, locals)
        expect(slimi_html.bytes).to eq(slim_html.bytes)
        expect(slim_html.bytes).to eq(expected_html.bytes)
      end

      it 'evaluates each if separately and keeps the following siblings in place' do
        html = slimi_template.new { slim }.render(scope, locals)
        expect(html.bytes).to eq(expected_html.bytes)
        if slim.include?('show_first?')
          expect(html).to eq('<div><p>The first paragraph</p><p>The second paragraph</p></div>')
        else
          expect(html).to include('<span>After</span></div><footer>Next</footer>')
          expect(html.include?('The first paragraph')).to eq(locals.fetch(:show_first))
          expect(html.include?('The second paragraph')).to eq(locals.fetch(:show_second))
          expect(html).to include('<p>The first paragraph</p><p>The second paragraph</p>') if locals.values_at(:show_first, :show_second).all?
        end
      end
    end
  end
end
