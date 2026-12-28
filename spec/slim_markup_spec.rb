# frozen_string_literal: true

require 'slim'
require 'tmpdir'

RSpec.describe 'Slim' do
  slimi_template = Slimi::Template
  slim_template = Slim::Template

  { '/!' => ['<!--', '-->'], 'css:' => ['<style>', '</style>'], 'javascript:' => ['<script>', '</script>'] }.each do |prefix, (opening, closing)|
    ['let x=#{ "日" };', '#{ "a" }#{ "b" }!', '前\#{skip}#{ "<日>" }#{{ "<本>" }}後'].each do |body|
      it "renders #{prefix} #{body} like Slim" do
        source = "#{prefix} #{body}"
        expect(slimi_template.new { source }.render).to eq(slim_template.new { source }.render)
      end
    end

    it "preserves text after quoted braces in #{prefix}" do
      source = [prefix, '#{ "{" }!#{ "}" }?'].join(' ')
      expect(slimi_template.new { source }.render).to eq("#{opening}{!}?#{closing}")
    end

    it "normalizes indentation in #{prefix} while retaining original byte ranges" do
      source = [prefix, '  前#{ "日" }', '    #{ "本" }!', ''].join("\r\n")
      expect(slimi_template.new { source }.render).to eq(slim_template.new { source }.render)
      locations = Slimi.parse(source).document.each_descendant(type: Slimi::InterpolationNode).map(&:content_location)
      expect(locations.map { |location| source.byteslice(location.start_byte_offset...location.end_byte_offset) }).to eq([' "日" ', ' "本" '])
    end
  end

  it 'preserves literal interpolation markers in JavaScript' do
    source = 'javascript: %slimi0%1%#{ "日" }'
    expect(slimi_template.new { source }.render).to eq('<script>%slimi0%1%日</script>')
  end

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
    expect { Slimi.compile(source, disable_engines: [:javascript]) }.to raise_error(Slimi::Errors::CompileError, /javascript is disabled/)
  end

  it 'raises instead of dropping an unknown doctype' do
    expect { Slimi.compile("doctype unknown\n") }.to raise_error(ArgumentError, /Invalid doctype unknown/)
  end

  it 'identifies the missing converter when Tilt cannot load it' do
    allow(Tilt).to receive(:[]).with(:markdown).and_raise(LoadError)
    expect { Slimi.compile('markdown: Hi') }.to raise_error(Slimi::Errors::CompileError, /Tilt converter for markdown/)
  end

  it 'derives Markdown heading IDs from each render' do
    template = slimi_template.new { 'markdown: # Hello #{name}' }
    expect(template.render(Object.new, name: 'Alice')).to eq("<h1 id=\"hello-alice\">Hello Alice</h1>\n")
    expect(template.render(Object.new, name: 'Bob')).to eq("<h1 id=\"hello-bob\">Hello Bob</h1>\n")
  end

  it 'applies Markdown options to interpolated headings' do
    template = slimi_template.new(markdown: { auto_ids: false }) { 'markdown: # #{name}' }
    expect(template.render(Object.new, name: 'Alice')).to eq("<h1>Alice</h1>\n")
  end

  it 'converts static Markdown only once during compilation' do
    allow(Tilt).to receive(:[]).with(:markdown).and_call_original
    template = slimi_template.new { 'markdown: Hello Alice' }
    2.times { expect(template.render).to eq("<p>Hello Alice</p>\n") }
    expect(Tilt).to have_received(:[]).with(:markdown).once
  end

  it 'parses emphasis, links and paragraph breaks in interpolated Markdown' do
    template = slimi_template.new { ['markdown:', '  Hello #{name}', '  #{body}'].join("\r\n") }
    html = template.render(Object.new, name: '**Alice**', body: "[link](/a)\n\nNext")
    expect(html).to eq("<p>Hello <strong>Alice</strong>\n<a href=\"/a\">link</a></p>\n\n<p>Next</p>\n")
  end

  it 'escapes HTML before Markdown conversion unless interpolation is raw' do
    template = slimi_template.new { 'markdown: #{value} #{{html}}' }
    output = template.render(Object.new, value: %q(<b>&"'</b>), html: '<b>A</b>')
    expect(output).to eq("<p>&lt;b&gt;&amp;\"'&lt;/b&gt; <b>A</b></p>\n")
  end

  it 'checks HTML safety on the original Markdown value' do
    value = Object.new
    allow(value).to receive_messages(html_safe?: true, to_s: '<b>A</b>')
    template = slimi_template.new(use_html_safe: true) { 'markdown: #{value}' }
    expect(template.render(Object.new, value: value)).to eq("<p><b>A</b></p>\n")
  end

  it 'honors disable_escape in Markdown' do
    template = slimi_template.new(disable_escape: true) { 'markdown: #{value}' }
    expect(template.render(Object.new, value: '<b>A</b>')).to eq("<p><b>A</b></p>\n")
  end

  it 'passes escaped and raw expressions to Markdown' do
    allow(Tilt).to receive(:[]).with(:markdown).and_return(Tilt::PlainTemplate)
    source = 'markdown: Hello #{name} #{{name}}'
    expect(slimi_template.new { source }.render(Object.new, name: '<a>')).to eq('Hello &lt;a&gt; <a>')
  end

  it 'preserves a marker decoded by Markdown and evaluates the expression once' do
    items = %w[A B]
    template = slimi_template.new { 'markdown: %slimi0&#37;1% #{items.shift}' }
    expect(template.render(Object.new, items: items)).to eq("<p>%slimi0%1% A</p>\n")
    expect(items).to eq(%w[B])
  end

  it 'preserves markers decoded by Markdown without interpolation' do
    expect(slimi_template.new { 'markdown: %slimi0&#37;1%' }.render).to eq("<p>%slimi0%1%</p>\n")
  end

  it 'keeps decoded duplicate and out-of-range numbers alongside escaped and raw expressions' do
    items = %w[<a> <b> C]
    template = slimi_template.new { 'markdown: #{items.shift} %slimi0&#37;1% %slimi0&#37;9% #{{items.shift}}' }
    expect(template.render(Object.new, items: items)).to eq("<p>&lt;a&gt; %slimi0%1% %slimi0%9% <b></b></p>\n")
    expect(items).to eq(%w[C])
  end

  [%w[1 1], %w[1 3], %w[2 1], %w[1], []].each do |numbers|
    it "rejects converted interpolation numbers #{numbers.inspect} before rendering" do
      renderer = instance_double(Slimi::EmbeddedRenderer)
      allow(Slimi::EmbeddedRenderer).to receive(:new).and_return(renderer)
      allow(renderer).to receive(:render) do |text|
        marker = text.split.first.delete_suffix('1%')
        numbers.map { |number| "#{marker}#{number}%" }.join
      end
      expect { Slimi.compile('rdoc: #{first} #{second}') }.to raise_error(Slimi::Errors::CompileError, /interpolation/)
    end
  end

  it 'wraps CoffeeScript output with the supplied attributes' do
    allow(Tilt).to receive(:[]).with(:coffee).and_return(Tilt::PlainTemplate)
    expect(slimi_template.new { "coffee[type='module']: x" }.render).to eq('<script type="module">x</script>')
  end

  it 'shares locals across nested Slim and text partials' do
    Dir.mktmpdir do |directory|
      File.write(File.join(directory, 'header.slim'), 'p: include greeting.txt')
      File.write(File.join(directory, 'greeting.txt'), 'Hello #{name}')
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
