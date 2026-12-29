# frozen_string_literal: true

require 'json'
require 'slim'
require_relative 'support/slim_examples'

class SlimExampleScope
  def hello_world(text = 'Hello World from @env', opts = {})
    text += (opts.to_a * ' ') if opts.any?
    if block_given?
      "#{text} #{yield} #{text}"
    else
      text
    end
  end

  def show_first?(show)
    show
  end

  def shout(text = 'Hello', opts = {})
    text += (opts.to_a * ' ') if opts.any?
    text
  end
end

RSpec.describe 'Slim' do
  template = Slimi::Template
  path = 'docs/slim_specification.md'
  markdown = File.read(File.expand_path(path, File.dirname(__dir__)), encoding: 'UTF-8', universal_newline: true)

  def syntax_tree(node, depth = 0)
    name = node.class.name.delete_prefix('Slimi::').delete_suffix('Node')
    value = node.is_a?(Slimi::TagNode) ? node.name : node.slice
    line = depth.zero? ? name : "#{'  ' * depth}#{name} #{JSON.generate(value)}"
    [line, *node.children.flat_map { |child| syntax_tree(child, depth + 1) }]
  end

  def source_range(location)
    [location.slice, location.start_byte_offset, location.end_byte_offset]
  end

  examples = SlimExamples.new(markdown, path:).read

  it 'reads all rendering, syntax tree and diagnostic examples' do
    expect(examples.values.count { |blocks| blocks.key?('HTML') }).to eq(107)
    expect(examples.values.count { |blocks| blocks.key?('Slim 5.2.2 HTML (JSON)') }).to eq(1)
    expect(examples.size).to eq(111)
    expect(examples.values.count { |blocks| blocks.key?('Syntax tree') }).to eq(107)
    expect(examples.values.count { |blocks| blocks.key?('Parse errors') }).to eq(4)
  end

  examples.each do |title, blocks|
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
            expect(result.errors.first.error_class.name.delete_prefix('Slimi::Errors::')).to eq(blocks.fetch('Parse errors').chomp)
            expect([error.line_number, error.column]).to eq(blocks.fetch(:position))
          end
        end
      elsif blocks.key?('Syntax tree')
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
      end

      if blocks.key?('HTML')
        let(:expected_html) do
          blocks.fetch('HTML').delete_suffix("\n")
        end

        let(:locals) do
          blocks.fetch('Local variables')
        end

        let(:options) do
          blocks.fetch('Options')
        end

        let(:scope) do
          SlimExampleScope.new
        end

        def render(engine)
          engine.new(options) { slim }.render(scope, locals)
        end

        it 'renders the expected HTML with Slimi' do
          expect(render(template).bytes).to eq(expected_html.bytes)
        end

        it 'renders the expected HTML with Slim' do
          expect(render(Slim::Template).bytes).to eq(blocks.fetch('Slim 5.2.2 HTML (JSON)', expected_html).bytes)
        end
      end
    end
  end

  describe SlimExamples do
    let(:source) do
      <<~MARKDOWN
        #### Inline text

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
