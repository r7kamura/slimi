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

  it 'renders Markdown before substituting escaped and raw expressions' do
    allow(Tilt).to receive(:[]).with(:markdown).and_return(Tilt::PlainTemplate)
    source = 'markdown: Hello #{name} #{{name}}'
    expect(slimi_template.new { source }.render(Object.new, name: '<a>')).to eq('Hello &lt;a&gt; <a>')
  end

  ['%slimi0&#37;1%', '%slimi0&#x25;1%', '&#37;slimi0%1%'].each do |literal|
    ['', '/'].each do |prefix|
      it "rejects #{literal} when an unused link drops the interpolation after #{prefix.inspect}" do
        allow_any_instance_of(Slimi::MarkupCompiler).to receive(:markdown_tag).and_return('0')
        source = "markdown:\n  #{literal}\n\n  [unused]: #{prefix}\#{items.shift}"
        items = %w[A B]
        expect { slimi_template.new { source }.render(Object.new, items: items) }
          .to raise_error(Slimi::Errors::CompileError, /interpolation/)
        expect(items).to eq(%w[A B])
      end
    end
  end

  it 'rejects a decoded substitute for the second interpolation before evaluating either expression' do
    allow_any_instance_of(Slimi::MarkupCompiler).to receive(:markdown_tag).and_return('0')
    source = <<~'SLIM'
      markdown:
        #{items.shift} %slimi0&#37;2%

        [unused]: /#{{items.shift}}
    SLIM
    items = %w[A B]
    expect { slimi_template.new { source }.render(Object.new, items: items) }
      .to raise_error(Slimi::Errors::CompileError, /interpolation/)
    expect(items).to eq(%w[A B])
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
    expect(template.render(Object.new, items: items)).to eq("<p>&lt;a&gt; %slimi0%1% %slimi0%9% <b></p>\n")
    expect(items).to eq(%w[C])
  end

  it 'uses distinct short heading IDs for separate blocks and inserts values after conversion' do
    source = ['markdown: # Hello #{name}'] * 2
    2.times do
      template = slimi_template.new { source.join("\n") }
      html = template.render(Object.new, name: '**Ada**')
      expect(html).to match(%r{\A(?:<h1 id="hello-slimi[a-z0-9]{1,13}1">Hello \*\*Ada\*\*</h1>\n){2}\z})
      expect(html.lines.uniq.size).to eq(2)
      expect(template.render(Object.new, name: '**Ada**')).to eq(html)
    end
  end

  it 'skips literal prefixes and preserves decoded lookalikes in Markdown' do
    allow_any_instance_of(Slimi::MarkupCompiler).to receive(:markdown_tag).and_return('0')
    template = slimi_template.new do
      <<~'SLIM'
        markdown:
          # Hello #{items.shift} #{{items.shift}}

          %slimi0% %slimi1&#37;1% %slimi2&#37;1%
      SLIM
    end
    items = %w[<a> <b> C]
    expect(template.render(Object.new, items: items)).to eq(<<~HTML)
      <h1 id="hello-slimi0-1-slimi0-2">Hello &lt;a&gt; <b></h1>

      <p>%slimi0% %slimi1%1% %slimi2%1%</p>
    HTML
    expect(items).to eq(%w[C])
  end

  it 'rejects a link definition that would evaluate the same expression twice' do
    items = %w[A B]
    source = "markdown:\n  [a][x] [b][x]\n\n  [x]: /\#{items.shift}"
    expect { slimi_template.new { source }.render(Object.new, items:) }.to raise_error(Slimi::Errors::CompileError, /interpolation/)
    expect(items).to eq(%w[A B])
  end

  %w[asciidoc rdoc textile].each do |engine|
    it "keeps the v1 heading marker for #{engine}" do
      renderer = instance_double(Slimi::EmbeddedRenderer)
      allow(Slimi::EmbeddedRenderer).to receive(:new).and_return(renderer)
      allow(renderer).to receive(:render) { |text| text }
      Slimi.compile("#{engine}: == Hello \#{name}")
      expect(renderer).to have_received(:render).with('== Hello slimi72a9dd0af9e2124f1f0194b02cfb2dcea9ca2cb3efa033f90288fb25cbe5f09ex1%').once
    end
  end

  it 'converts once at compile time when markers survive' do
    renderer = instance_double(Slimi::EmbeddedRenderer)
    allow(Slimi::EmbeddedRenderer).to receive(:new).and_return(renderer)
    allow(renderer).to receive(:render) { |text| text }
    template = slimi_template.new { 'markdown: #{name}' }
    expect(renderer).to have_received(:render).with(/\A%slimi[a-z0-9]+%1%\z/).once
    2.times { template.render(Object.new, name: 'Ada') }
    expect(renderer).to have_received(:render).once
  end

  it 'propagates converter errors without retrying' do
    renderer = instance_double(Slimi::EmbeddedRenderer)
    allow(Slimi::EmbeddedRenderer).to receive(:new).and_return(renderer)
    allow(renderer).to receive(:render).and_raise('conversion failed')
    expect { Slimi.compile('markdown: #{name}') }.to raise_error(RuntimeError, 'conversion failed')
    expect(renderer).to have_received(:render).once
  end

  it 'renders both interpolations in a Markdown link' do
    source = 'markdown: [#{1}](#{"#2"})'
    expect(slimi_template.new { source }.render).to eq(<<~HTML)
      <p><a href="#2">1</a></p>
    HTML
  end

  it 'evaluates each Markdown link URL before its label exactly once' do
    source = 'markdown: [#{record.call("label")}](#{record.call("url")}) [#{{items.shift}}](#{{items.shift}})'
    calls = []
    items = %w[a&b <first> c&d <second> extra]
    record = lambda do |name|
      calls << name
      items.shift
    end
    expect(slimi_template.new { source }.render(Object.new, items:, record:)).to eq(<<~HTML)
      <p><a href="a&amp;b">&lt;first&gt;</a> <a href="c&d"><second></a></p>
    HTML
    expect(calls).to eq(%w[url label])
    expect(items).to eq(%w[extra])
  end

  [%w[1 1], %w[1 3], %w[2 2], %w[0 1], %w[01 2], %w[1 x], %w[2 x 1], %w[1], []].each do |numbers|
    it "rejects converted interpolation numbers #{numbers.inspect} before rendering" do
      renderer = instance_double(Slimi::EmbeddedRenderer)
      allow(Slimi::EmbeddedRenderer).to receive(:new).and_return(renderer)
      allow(renderer).to receive(:render) do |text|
        marker = text.split.first.delete_suffix('1%')
        numbers.map { |number| "#{marker}#{number}%" }.join
      end
      expect { Slimi.compile('markdown: #{first} #{second}') }.to raise_error(Slimi::Errors::CompileError, /interpolation/)
      expect(renderer).to have_received(:render).once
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
