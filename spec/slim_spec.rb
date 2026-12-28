# frozen_string_literal: true

require 'json'
require 'temple'
require_relative 'support/slim_examples'

RSpec.describe 'Slim' do
  template = Temple::Templates::Tilt(Slimi::Engine, register_as: 'slimi')
  markdown = File.read(File.expand_path('../docs/slim_specification.md', __dir__), encoding: 'UTF-8', universal_newline: true)

  def syntax_tree(node, depth = 0)
    name = node.class.name.delete_prefix('Slimi::').delete_suffix('Node')
    value = node.is_a?(Slimi::TagNode) ? node.name : node.slice
    line = depth.zero? ? name : "#{'  ' * depth}#{name} #{JSON.generate(value)}"
    [line, *node.children.flat_map { |child| syntax_tree(child, depth + 1) }]
  end

  def source_range(location)
    [location.slice, location.start_byte_offset, location.end_byte_offset]
  end

  SlimExamples.new(markdown).read.each do |title, blocks|
    context title do
      let(:slim) do
        blocks.fetch('Slim')
      end

      let(:result) do
        Slimi.parse(slim)
      end

      if blocks.key?('Parse errors')
        it 'reports one diagnostic at the marked position' do
          expect(result.errors.size).to eq(1)
          expect(result.errors.first.message).to eq(blocks.fetch('Diagnostic').chomp)
          location = result.errors.first.location
          expect([location.start_line, location.start_character_column]).to eq(blocks.fetch(:position))
          expect(location.byte_length).to eq(0)
        end

        it 'reports the expected syntax error at the marked position' do
          expect { template.new { slim }.render }.to raise_error(Slimi::Errors::SlimSyntaxError) do |error|
            expect(error.class.name.delete_prefix('Slimi::Errors::')).to eq(blocks.fetch('Parse errors').chomp)
            expect([error.line_number, error.column - 1]).to eq(blocks.fetch(:position))
          end
        end
      else
        it 'parses the expected syntax tree without diagnostics' do
          expect(result.errors).to be_empty
          expect(syntax_tree(result.document)).to eq(blocks.fetch('Syntax tree').lines(chomp: true))
        end

        it 'locates each interpolation and its Ruby content' do
          interpolations = result.document.each_descendant(type: Slimi::InterpolationNode).map do |node|
            [source_range(node.location), source_range(node.content_location)]
          end
          expect(interpolations).to eq(blocks.fetch('Interpolations', []))
        end

        if blocks.key?('Ruby ranges')
          it 'locates each Ruby expression and splat' do
            ranges = result.document.each_descendant(type: Slimi::RubyExpressionNode).map do |node|
              source_range(node.content_location)
            end
            expect(ranges).to eq(blocks.fetch('Ruby ranges'))
          end
        end

        if blocks.key?('Legacy rendering')
          it 'records the legacy rendering error' do
            expect { template.new(blocks.fetch('Options')) { slim }.render(Object.new, blocks.fetch('Local variables')) }.to raise_error(Slimi::Errors::SlimSyntaxError) do |error|
              expect(error.class.name.delete_prefix('Slimi::Errors::')).to eq(blocks.fetch('Legacy rendering').chomp)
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

    it 'requires a diagnostic for every legacy exception' do
      markdown = "#{source.sub('p Hello', '👉👈%p')}\nParse errors\n\n```text\nUnknownLineIndicatorError\n```\n"
      expect { described_class.new(markdown).read }.to raise_error(/Missing Diagnostic/)
    end

    it 'requires a marked position for an error' do
      expect { described_class.new("#{source}\nParse errors\n\n```text\nUnknownLineIndicatorError\n```\n\nDiagnostic\n\n```text\nUnknown line indicator\n```\n").read }.to raise_error(/Expected one error position/)
    end
  end
end
