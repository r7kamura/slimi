# frozen_string_literal: true

require 'slim'
require 'tmpdir'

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
    expect { Slimi::Engine.new(disable_engines: [:javascript]).call(source) }.to raise_error(Slimi::Errors::CompileError, /javascript is disabled/)
  end

  it 'raises instead of dropping an unknown doctype' do
    expect { Slimi::Engine.new.call("doctype unknown\n") }.to raise_error(ArgumentError, /Invalid doctype unknown/)
  end

  it 'identifies the missing converter when Tilt cannot load it' do
    allow(Tilt).to receive(:[]).with(:markdown).and_raise(LoadError)
    expect { Slimi.compile('markdown: Hi') }.to raise_error(Slimi::Errors::CompileError, /Tilt converter for markdown/)
  end

  it 'renders Markdown before substituting escaped and raw expressions' do
    allow(Tilt).to receive(:[]).with(:markdown).and_return(Tilt::PlainTemplate)
    source = %q(markdown: Hello #{name} #{{name}})
    expect(slimi_template.new { source }.render(Object.new, name: '<a>')).to eq('Hello &lt;a&gt; <a>')
  end

  it 'wraps CoffeeScript output with the supplied attributes' do
    allow(Tilt).to receive(:[]).with(:coffee).and_return(Tilt::PlainTemplate)
    expect(slimi_template.new { "coffee[type='module']: x" }.render).to eq('<script type="module">x</script>')
  end

  it 'shares locals across nested Slim and text partials' do
    Dir.mktmpdir do |directory|
      File.write(File.join(directory, 'header.slim'), 'p: include greeting.txt')
      File.write(File.join(directory, 'greeting.txt'), %q(Hello #{name}))
      template = slimi_template.new(include_dirs: [directory]) { 'include header' }
      expect(template.render(Object.new, name: '<a>')).to eq('<p>Hello &lt;a&gt;</p>')
    end
  end

  it 'uses the last colon in one-line Ruby like Slim' do
    source = "ruby: a = { b: 1 }\n= a[:b]\n"
    expect { slimi_template.new { source }.render }.to raise_error(SyntaxError)
    expect { Slim::Template.new { source }.render }.to raise_error(SyntaxError)
  end
end
