# frozen_string_literal: true

require 'slim'
require 'temple'
require_relative 'support/slim_examples'

RSpec.describe 'Slim' do
  slimi_template = Temple::Templates::Tilt(Slimi::Engine)
  slim_template = Temple::Templates::Tilt(Slim::Engine)
  markdown = File.read(File.expand_path('../docs/slim_markup.md', __dir__), encoding: 'UTF-8', universal_newline: true)
  examples = SlimExamples.new(markdown).read

  it 'reads the markup examples' do
    expect(examples.size).to eq(13)
  end

  examples.each do |title, blocks|
    context title.sub('slim_specification.md', 'slim_markup.md') do
      let(:slim) do
        blocks.fetch('Slim')
      end

      let(:locals) do
        blocks.fetch('Local variables')
      end

      let(:options) do
        blocks.fetch('Options')
      end

      let(:expected_html) do
        blocks.fetch('HTML').delete_suffix("\n")
      end

      it 'renders the expected HTML' do
        html = slimi_template.new(options) { slim }.render(Object.new, locals)
        expect(html.bytes).to eq(expected_html.bytes)
      end

      it 'matches Slim 5.2.2 byte for byte' do
        slimi_html = slimi_template.new(options) { slim }.render(Object.new, locals)
        slim_html = slim_template.new(options) { slim }.render(Object.new, locals)
        expect(slimi_html.bytes).to eq(slim_html.bytes)
        expect(slim_html.bytes).to eq(expected_html.bytes)
      end
    end
  end

  it 'keeps a delimited attribute and a following Ruby attribute on a JavaScript block' do
    source = "javascript[type=\"module\"] id=(1 + 1):\n  foo\n"
    html = slimi_template.new { source }.render
    expect(html).to eq('<script id="2" type="module">foo</script>')
  end

  it 'renders a JavaScript block whose quoted attribute contains a colon' do
    source = "javascript[title=\"a: b\"]:\n  foo\n"
    html = slimi_template.new { source }.render
    expect(html).to eq(slim_template.new { source }.render)
    expect(html).to eq('<script title="a: b">foo</script>')
  end

  it 'keeps a colon inside delimited JavaScript attributes from starting a block' do
    source = 'javascript[title="a: b"]'
    expect(Slimi.parse(source).document.body.first).to be_a(Slimi::TagNode)
  end

  it 'parses interpolated JavaScript header attributes and rejects them during compilation' do
    source = <<~'SLIM'
      javascript[type="#{kind}"]:
        alert(#{name})
    SLIM
    document = Slimi.parse(source).document
    expect(document.each_descendant(type: Slimi::RubyNode).map(&:ruby_source)).to eq(%w[kind name])
    expect { Slimi::Engine.new.call(source) }.to raise_error(Slimi::UnsupportedFeatureError, /attribute interpolation/)
  end

  it 'renders a strict doctype for the HTML format' do
    source = "doctype strict\n"
    html = slimi_template.new(format: :html) { source }.render
    expect(html).to eq(slim_template.new(format: :html) { source }.render)
    expect(html).to eq('<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01//EN" "http://www.w3.org/TR/html4/strict.dtd">')
  end

  it 'raises instead of dropping a disabled JavaScript engine' do
    source = "javascript:\n  a\n"
    expect { Slimi::Engine.new(disable_engines: [:javascript]).call(source) }.to raise_error(Temple::FilterError, /javascript is disabled/)
  end

  it 'raises instead of dropping an unknown doctype' do
    expect { Slimi::Engine.new.call("doctype unknown\n") }.to raise_error(ArgumentError, /Invalid doctype unknown/)
  end

  it 'raises instead of dropping Markdown interpolation' do
    source = "markdown:\n  \#{name}\n"
    expect { Slimi::Engine.new.call(source) }.to raise_error(Slimi::UnsupportedFeatureError, /markdown interpolation/)
  end

  it 'raises a parse error for an embedded engine that is not implemented' do
    result = Slimi.parse("coffee:\n  a\n")
    expect(result).not_to be_success
    expect(result.errors.first.message).to include('Unknown line indicator')
  end

  it 'records the Slim one-line Ruby colon difference' do
    source = "ruby: a = { b: 1 }\n= a[:b]\n"
    expect(Slimi::Engine.new.call(source)).to include('a = { b: 1 }')
    expect { Slim::Template.new { source }.render }.to raise_error(SyntaxError)
  end
end
