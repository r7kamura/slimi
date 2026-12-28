# frozen_string_literal: true

require 'slim'

RSpec.describe 'Slim' do
  slimi_template = Slimi::Template
  slim_template = Slim::Template

  it 'ignores attributes following a delimited list on a JavaScript block' do
    source = "javascript[type=\"module\"] id=(1 + 1):\n  foo\n"
    html = slimi_template.new { source }.render
    expect(html).to eq(slim_template.new { source }.render)
  end

  it 'renders a JavaScript block whose quoted attribute contains a colon' do
    source = "javascript[title=\"a: b\"]:\n  foo\n"
    html = slimi_template.new { source }.render
    expect(html).to eq(slim_template.new { source }.render)
    expect(html).to eq('<script title="a: b">foo</script>')
  end

  it 'rejects a JavaScript header cut off inside a quoted attribute' do
    source = 'javascript[title="a: b"]'
    expect { slimi_template.new { source } }.to raise_error(Slimi::Parser::SyntaxError)
  end

  it 'renders interpolated JavaScript header attributes' do
    source = <<~'SLIM'
      javascript[type="#{kind}"]:
        alert(#{name})
    SLIM
    document = Slimi.parse(source).document
    expect(document.each_descendant(type: Slimi::RubyNode).map(&:ruby_source)).to eq(%w[kind name])
    locals = { kind: 'module', name: 'x' }
    expect(slimi_template.new { source }.render(Object.new, locals)).to eq(slim_template.new { source }.render(Object.new, locals))
  end

  it 'renders a strict doctype for the HTML format' do
    source = "doctype strict\n"
    html = slimi_template.new(format: :html) { source }.render
    expect(html).to eq(slim_template.new(format: :html) { source }.render)
    expect(html).to eq('<!DOCTYPE html PUBLIC "-//W3C//DTD HTML 4.01//EN" "http://www.w3.org/TR/html4/strict.dtd">')
  end

  it 'raises instead of dropping a disabled JavaScript engine' do
    source = "javascript:\n  a\n"
    expect { Slimi::Engine.new(disable_engines: [:javascript]).call(source) }.to raise_error(Slimi::UnsupportedFeatureError, /javascript is disabled/)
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

  it 'uses the last colon in one-line Ruby like Slim' do
    source = "ruby: a = { b: 1 }\n= a[:b]\n"
    expect { slimi_template.new { source }.render }.to raise_error(SyntaxError)
    expect { Slim::Template.new { source }.render }.to raise_error(SyntaxError)
  end
end
