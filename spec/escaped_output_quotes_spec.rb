# frozen_string_literal: true

require 'slim'
require_relative 'support/slim_examples'

RSpec.describe 'Escaped output quotes', type: :feature do
  markdown = File.read(File.expand_path('../docs/slim_escaped_output_quotes.md', __dir__), encoding: 'UTF-8', universal_newline: true)
  template = Temple::Templates::Tilt(Slimi::Engine, register_as: 'slimi')

  SlimExamples.new(markdown).read.each do |title, blocks|
    context title.sub('slim_specification.md', 'slim_escaped_output_quotes.md') do
      let(:slim) do
        blocks.fetch('Slim')
      end

      let(:expected_html) do
        blocks.fetch('HTML').delete_suffix("\n")
      end

      it 'renders the expected HTML with Slim' do
        expect(Slim::Template.new { slim }.render).to eq(expected_html)
      end

      it 'renders the expected HTML with Slimi' do
        expect(template.new { slim }.render).to eq(expected_html)
      end
    end
  end
end
