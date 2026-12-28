# frozen_string_literal: true

RSpec.describe Slimi::Engine do
  subject(:engine) do
    described_class.new(file: 'example.html.slim')
  end

  describe 'rendering options' do
    let(:source) do
      "div\n  p.title title=value Hi\n  span ok"
    end

    def render(template, **options)
      value = %q(a'"&<>)
      eval(described_class.new(options).call(template), binding)
    end

    it 'only closes dynamic XML tags early for an explicit slash' do
      expect(render('*{tag: "p"}', format: :xml)).to eq('<p></p>')
      expect(render("*{tag: 'p'}\n  / skip", format: :xml)).to eq('<p></p>')
      expect(render('*{tag: "p"} hi', format: :xml)).to eq('<p>hi</p>')
      expect(render('*{tag: "p"} /', format: :xml)).to eq('<p />')
    end

    it 'ignores the implicit tag name when applying autoclose' do
      expect(render('*{tag: "p"}', autoclose: ['div'])).to eq('<p></p>')
    end

    it 'omits values for true attributes expanded in XML' do
      expect(render('div *{checked: true}', format: :xml)).to eq('<div checked />')
      expect(render('*{tag: "p", checked: true}', format: :xml)).to eq('<p checked></p>')
      expect(render('div data={a: true} checked=true', format: :xml)).to eq('<div checked data-a />')
      expect(render('div aria={flag: true}', format: :xml)).to eq('<div aria-flag />')
      expect(render('div checked=true', format: :xml)).to eq('<div checked="" />')
      expect(render('div checked=true', format: :xml, pretty: true)).to eq('<div checked=""></div>')
    end

    it 'rejects invalid formats before parsing the template' do
      expect { render('div/', format: 'xhtml') }.to raise_error(ArgumentError)
      expect { render('div/ hi', format: :invalid) }.to raise_error(ArgumentError)
      expect { render('div/ hi', format: :xml) }.to raise_error(Slimi::Parser::SyntaxError)
    end

    it 'uses compact markup and double quotes by default' do
      expect(render(source)).to eq('<div><p class="title" title="a&#39;&quot;&amp;&lt;&gt;">Hi</p><span>ok</span></div>')
    end

    it 'indents block content and keeps adjacent inline tags together' do
      expect(render("div\n  span x\n  span y\n  p= value", pretty: true)).to eq(<<~HTML.chomp)
        <div>
          <span>x</span><span>y</span>
          <p>
            a&#39;&quot;&amp;&lt;&gt;
          </p>
        </div>
      HTML
    end

    it 'preserves preformatted text' do
      expect(render("div\n  pre\n    | A\n      B", pretty: true)).to eq("<div>\n  <pre>A\nB</pre>\n</div>")
    end

    it 'quotes literal, interpolated and dynamic attributes without escaping twice' do
      template = %q(p id="it's &" lang="x#{value}" title=value)
      expect(render(template, attr_quote: "'")).to eq("<p id='it&#39;s &amp;' lang='xa&#39;&quot;&amp;&lt;&gt;' title='a&#39;&quot;&amp;&lt;&gt;'></p>")
    end

    it 'uses single quotes for expanded and splatted attributes' do
      expect(render('p data={title: value}', attr_quote: "'")).to eq("<p data-title='a&#39;&quot;&amp;&lt;&gt;'></p>")
      expect(render('input *{disabled: true, title: value}', attr_quote: "'")).to eq("<input disabled='' title='a&#39;&quot;&amp;&lt;&gt;' />")
    end

    it 'quotes the XML declaration and keeps tags containing only Slim comments empty' do
      template = "doctype xml\nhtml\n  p\n    / hidden"
      expect(render(template, attr_quote: "'", pretty: true)).to eq(<<~HTML.chomp)
        <?xml version='1.0' encoding='utf-8' ?>
        <html>
          <p></p>
        </html>
      HTML
    end

    it 'indents multiline output without changing attribute whitespace' do
      template = %q(p(title=("a\nb"))= "a\nb")
      expect(render(template, pretty: true)).to eq("<p title=\"a\nb\">\n  a\n  b\n</p>")
    end

    it 'combines indentation and single quotes' do
      expect(render(source, attr_quote: "'", pretty: true)).to eq(<<~HTML.chomp)
        <div>
          <p class='title' title='a&#39;&quot;&amp;&lt;&gt;'>
            Hi
          </p>
          <span>ok</span>
        </div>
      HTML
    end
  end

  it 'reports a missing attribute delimiter' do
    expect { engine.call("div[\n  class=\"a\"\n") }.to raise_error(Slimi::Parser::SyntaxError)
  end

  ['div(*)', 'div[*]', 'div *nil'].each do |source|
    it "evaluates #{source} as a nil splat during rendering" do
      template = Slimi::Template.new { source }
      expect { template.render }.to raise_error(NoMethodError) do |error|
        expect(error.name).to eq(:each)
        expect(error.receiver).to be_nil
      end
    end
  end

  it 'reports an unknown line indicator with its location' do
    expect { engine.call("div\n  $\n") }.to raise_error(Slimi::Parser::SyntaxError, /example.html.slim:2:2/)
  end

  it 'removes nested Slim comments' do
    expect(eval(engine.call("p\n  / a\n"))).to eq('<p></p>')
  end

  { '| #{a}' => [true, 4, 5], '| #{{a}}' => [false, 5, 6] }.each do |source, expected|
    it "preserves the escape flag and expression range for #{source}" do
      node = Slimi.parse(source).document.each_descendant(type: Slimi::InterpolationNode).first
      expect([node.escape?, node.content_location.start_byte_offset, node.content_location.end_byte_offset]).to eq(expected)
    end
  end

  it 'renders text without position metadata' do
    expect(eval(engine.call('| 1'))).to eq('1')
  end

  it 'renders nested text without position metadata' do
    expect(eval(engine.call('p a'))).to eq('<p>a</p>')
  end

  it 'passes the parsed document through the compiler and generator' do
    allow(Slimi).to receive(:parse).and_call_original
    allow(Slimi::Compiler).to receive(:new).and_call_original
    allow(Slimi::Generator).to receive(:new).and_call_original
    expect(eval(engine.call('p= "<"'))).to eq('<p>&lt;</p>')
    expect(Slimi).to have_received(:parse).once
    expect(Slimi::Compiler).to have_received(:new).once
    expect(Slimi::Generator).to have_received(:new).once
  end
end
