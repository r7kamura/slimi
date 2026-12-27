# frozen_string_literal: true

require 'temple'
require_relative 'support/slim_examples'

RSpec.describe 'Slim' do
  template = Temple::Templates::Tilt(Slimi::Engine, register_as: 'slimi')
  markdown = File.read(File.expand_path('../docs/slim_specification.md', __dir__), encoding: 'UTF-8', universal_newline: true)

  SlimExamples.new(markdown).read.each do |title, blocks|
    context title do
      let(:slim) do
        blocks.fetch('Slim')
      end

      if blocks.key?('Parse errors')
        it 'reports the expected syntax error at the marked position' do
          expect { template.new { slim }.render }.to raise_error(Slimi::Errors::SlimSyntaxError) do |error|
            expect(error.class.name.delete_prefix('Slimi::Errors::')).to eq(blocks.fetch('Parse errors').chomp)
            expect([error.line_number, error.column - 1]).to eq(blocks.fetch(:position))
          end
        end
      else
        it 'renders the expected HTML' do
          html = template.new(blocks.fetch('Options')) { slim }.render(Object.new, blocks.fetch('Local variables'))
          expect(html).to eq(blocks.fetch('HTML').delete_suffix("\n"))
        end
      end
    end
  end

  describe SlimExamples do
    let(:source) do
      <<~MARKDOWN
        ### Inline text

        Slim

        ```slim
        p Hello
        ```
      MARKDOWN
    end

    let(:html) do
      <<~MARKDOWN

        HTML

        ```html
        <p>Hello</p>
        ```
      MARKDOWN
    end

    it 'requires a rendering expectation even when a tree is present' do
      expect { described_class.new("#{source}\nSyntax tree\n\n```text\nDocument\n```\n").read }.to raise_error(/Missing HTML/)
    end

    it 'rejects duplicate expectations' do
      expect { described_class.new(source + html + html).read }.to raise_error(/Duplicate HTML/)
    end

    it 'rejects a mismatched fence language' do
      expect { described_class.new(source + html.sub('```html', '```text')).read }.to raise_error(/Wrong fence/)
    end

    it 'rejects an unclosed fence' do
      expect { described_class.new(source + html.delete_suffix("```\n")).read }.to raise_error(/Unclosed HTML/)
    end

    it 'requires a marked position for an error' do
      expect { described_class.new("#{source}\nParse errors\n\n```text\nUnknownLineIndicatorError\n```\n").read }.to raise_error(/Expected one error position/)
    end
  end
end
