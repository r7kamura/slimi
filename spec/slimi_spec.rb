# frozen_string_literal: true

RSpec.describe Slimi do
  subject do
    template.new(template_options) { source }.render
  end

  let(:template) do
    Slimi::Template
  end

  let(:template_options) do
    {}
  end

  it 'packages only the runtime files, documentation, license and version' do
    specification = Gem::Specification.load(File.expand_path('../slimi.gemspec', __dir__))

    expect(specification.files).to match_array(%w[
      LICENSE.txt
      README.md
      VERSION
      docs/performance.md
      docs/public_api.md
      docs/slim_guide.md
      docs/slim_specification.md
    ] + Dir['lib/**/*.rb'])
  end

  it 'does not expose the legacy Range class' do
    expect(described_class.const_defined?(:Range, false)).to be(false)
  end

  [
    [
      'tag with content',
      <<~SLIM,
        p a
      SLIM
      <<~HTML
        <p>a</p>
      HTML
    ],
    [
      'tag without content',
      <<~SLIM,
        p
      SLIM
      <<~HTML
        <p></p>
      HTML
    ],
    [
      'multi-line text',
      <<~SLIM,
        p
          | a
              b

            c
      SLIM
      <<~HTML
        <p>a
          b

        c</p>
      HTML
    ],
    [
      'text right after multi-byte tag name',
      <<~SLIM,
        あ。
          い
      SLIM
      <<~HTML
        <あ>。
         い</あ>
      HTML
    ],
    [
      'multi-line text in tag',
      <<~SLIM,
        p a
          b
      SLIM
      <<~HTML
        <p>a
        b</p>
      HTML
    ],
    [
      'multi-line javascript',
      <<~SLIM,
        javascript:
          if (a) {
            b
          }
      SLIM
      <<~HTML
        <script>if (a) {
          b
        }</script>
      HTML
    ],
    [
      'multi-line ruby',
      <<~SLIM,
        ruby:
          a = 1
          b = 2
        = b
      SLIM
      <<~HTML
        2
      HTML
    ],
    [
      'one-line ruby',
      <<~SLIM,
        ruby: a = { "b" => 1 }
        = a["b"]
      SLIM
      <<~HTML
        1
      HTML
    ],
    [
      'javascript with attributes',
      <<~SLIM,
        javascript type="module" id=(1 + 1):
          a
      SLIM
      <<~HTML
        <script id="2" type="module">a</script>
      HTML
    ],
    [
      'css with type attribute',
      <<~SLIM,
        css type="a":
          b
      SLIM
      <<~HTML
        <style type="a">b</style>
      HTML
    ],
    [
      'closed tag on last line without newline',
      <<~SLIM.chomp,
        p a
        br /
      SLIM
      <<~HTML
        <p>a</p><br />
      HTML
    ],
    [
      'tag with indented content',
      <<~SLIM,
        p
          | a
      SLIM
      <<~HTML
        <p>a</p>
      HTML
    ],
    [
      'white space markers in tag',
      <<~SLIM,
        b
        a> x
        b
        a< x
        b
        a<> x
        b
      SLIM
      <<~HTML
        <b></b><a>x</a> <b></b> <a>x</a><b></b> <a>x</a> <b></b>
      HTML
    ],
    [
      'white space markers in output',
      <<~SLIM,
        b
        => 1
        b
        =< 2
        b
        =<> 3
        b
      SLIM
      <<~HTML
        <b></b>1 <b></b> 2<b></b> 3 <b></b>
      HTML
    ],
    [
      'string literal right after output indicator',
      <<~SLIM,
        ='a'
        p='b'
      SLIM
      <<~HTML
        a<p>b</p>
      HTML
    ],
    [
      'white space markers in tag output',
      <<~SLIM,
        b
        a=> 1
        b
        a=< 2
        b
        a=<> 3
        b
      SLIM
      <<~HTML
        <b></b><a>1</a> <b></b> <a>2</a><b></b> <a>3</a> <b></b>
      HTML
    ],
    [
      'white space markers in verbatim text',
      <<~SLIM,
        b
        |> 1
        b
        |< 2
        b
        |<> 3
        b
      SLIM
      <<~HTML
        <b></b>1 <b></b> 2<b></b> 3 <b></b>
      HTML
    ],
    [
      'white space marker before attributes',
      <<~SLIM,
        a.b> href="c" d
        b
      SLIM
      <<~HTML
        <a class="b" href="c">d</a> <b></b>
      HTML
    ],
    [
      'inline HTML right after attributes',
      <<~SLIM,
        li id="a"<b>c</b>
      SLIM
      <<~HTML
        <li id="a"><b>c</b></li>
      HTML
    ],
    [
      'multiple spaces before text in tag',
      <<~SLIM,
        p  a
      SLIM
      <<~HTML
        <p> a</p>
      HTML
    ],
    [
      'double quote in output',
      <<~SLIM,
        = '"'
      SLIM
      <<~HTML
        &quot;
      HTML
    ],
    [
      'single quote in output',
      <<~SLIM,
        = "'"
      SLIM
      <<~HTML
        &#39;
      HTML
    ],
    [
      'shortcut attribute',
      <<~SLIM,
        div.a
      SLIM
      <<~HTML
        <div class="a"></div>
      HTML
    ],
    [
      'shortcut attribute without tag',
      <<~SLIM,
        .a
      SLIM
      <<~HTML
        <div class="a"></div>
      HTML
    ],
    [
      'code attribute',
      <<~SLIM,
        div a=1+1
      SLIM
      <<~HTML
        <div a="2"></div>
      HTML
    ],
    [
      'Array code attribute with mergable attribute name',
      <<~SLIM,
        div class=(%w[a b c])
      SLIM
      <<~HTML
        <div class="a b c"></div>
      HTML
    ],
    [
      'Hash data and aria attributes',
      <<~SLIM,
        a data={ b: 1, c: { d: "<" } } aria={ e: true, f: false }
      SLIM
      <<~HTML
        <a aria-e="" aria-f="false" data-b="1" data-c-d="&lt;"></a>
      HTML
    ],
    [
      'non-Hash data attribute',
      <<~SLIM,
        a data=1
      SLIM
      <<~HTML
        <a data="1"></a>
      HTML
    ],
    [
      'do-less control',
      <<~SLIM,
        - 2.times
          | a
      SLIM
      <<~HTML
        aa
      HTML
    ],
    [
      'do-less output',
      <<~SLIM,
        = 'foo'.gsub(/o/)
          | a
      SLIM
      <<~HTML
        faa
      HTML
    ],
    [
      'escaped interpolation',
      <<~'SLIM',
        p a \#{b} #{1}
        p title="\#{c}"
      SLIM
      <<~'HTML'
        <p>a #{b} 1</p><p title="#{c}"></p>
      HTML
    ],
    [
      'end-less if',
      <<~SLIM,
        - if true
          | a
      SLIM
      <<~HTML
        a
      HTML
    ],
    [
      'Ruby comment on last line without newline',
      <<~SLIM.chomp,
        - if true
          | a
          - # b
      SLIM
      <<~HTML
        a
      HTML
    ],
    [
      'splat attribute with hash literal',
      <<~SLIM,
        div *{ "id" => "foo", "class" => "bar" }
      SLIM
      <<~HTML
        <div class="bar" id="foo"></div>
      HTML
    ],
    [
      'splat attribute merged with shortcut and static attributes',
      <<~SLIM,
        div.a *{ "class" => "b" } id="x"
      SLIM
      <<~HTML
        <div class="a b" id="x"></div>
      HTML
    ],
    [
      'splat attribute with boolean values',
      <<~SLIM,
        div *{ "disabled" => true, "checked" => false, "name" => nil }
      SLIM
      <<~HTML
        <div disabled=""></div>
      HTML
    ],
    [
      'splat attribute with value containing special characters',
      <<~SLIM,
        div *{ "title" => "a&b" }
      SLIM
      <<~HTML
        <div title="a&amp;b"></div>
      HTML
    ],
    [
      'splat attribute with escaped sibling attribute',
      <<~SLIM,
        div *{ "k" => "v" } id="a&b"
      SLIM
      <<~HTML
        <div id="a&amp;b" k="v"></div>
      HTML
    ],
    [
      'splat attribute with unescaped sibling attribute',
      <<~SLIM,
        div *{ "k" => "v" } id=="<raw>"
      SLIM
      <<~HTML
        <div id="<raw>" k="v"></div>
      HTML
    ],
    [
      'splat attribute with false and nil sibling attributes',
      <<~SLIM,
        div *{ "k" => "v" } data-x=false data-y=nil
      SLIM
      <<~HTML
        <div k="v"></div>
      HTML
    ],
    [
      'splat attribute with true sibling attribute',
      <<~SLIM,
        div *{ "k" => "v" } data-x=true
      SLIM
      <<~HTML
        <div data-x="" k="v"></div>
      HTML
    ],
    [
      'splat attribute with mergeable array sibling attribute',
      <<~SLIM,
        div *{ "k" => "v" } class=["a", "b"]
      SLIM
      <<~HTML
        <div class="a b" k="v"></div>
      HTML
    ],
    [
      'splat attribute with boolean sibling attribute',
      <<~SLIM,
        div(*{ "k" => "v" } disabled)
      SLIM
      <<~HTML
        <div disabled="" k="v"></div>
      HTML
    ],
    [
      'splat attribute with nested hash value',
      <<~SLIM,
        div *{ "data" => { "a" => 1 } }
      SLIM
      <<~HTML
        <div data-a="1"></div>
      HTML
    ],
    [
      'splat attribute with mergeable array value containing nil and empty values',
      <<~SLIM,
        div *{ "class" => [nil, "a", ""] }
      SLIM
      <<~HTML
        <div class=" a "></div>
      HTML
    ],
    [
      'splat attribute on a tag after a tag with mergeable attribute',
      <<~SLIM,
        div class=["x"]
        div *{ "k" => "v" } id=[1, 2]
      SLIM
      <<~HTML
        <div class="x"></div><div id="[1, 2]" k="v"></div>
      HTML
    ]
  ].each do |(name, slim, html)|
    context "with #{name}" do
      let(:source) do
        slim
      end

      it 'returns expected HTML' do
        is_expected.to eq(html.delete_suffix("\n"))
      end
    end
  end

  context 'with double quote in html_safe String' do
    before do
      template_options[:use_html_safe] = true
      allow_any_instance_of(String).to receive(:html_safe?).and_return(true)
    end

    let(:source) do
      <<~SLIM
        = '"'
      SLIM
    end

    it 'returns expected HTML' do
      is_expected.to eq(
        '"'
      )
    end
  end

  context 'with splat attribute from a method returning a hash' do
    subject do
      scope = Object.new
      scope.define_singleton_method(:foo) { { 'id' => 'a', 'class' => 'y' } }
      template.new(template_options) { source }.render(scope)
    end

    let(:source) do
      <<~SLIM
        div.x *foo class="z"
      SLIM
    end

    it 'returns expected HTML' do
      is_expected.to eq(
        '<div class="x y z" id="a"></div>'
      )
    end
  end

  context 'with splat attribute producing an invalid attribute name' do
    let(:source) do
      <<~SLIM
        div *{ "a b" => "c" }
      SLIM
    end

    it 'raises an error at render time' do
      expect { subject }.to raise_error(Slimi::Errors::InvalidAttributeNameError)
    end
  end

  context 'with splat attribute conflicting with an unmergeable attribute' do
    let(:source) do
      <<~SLIM
        div id="x" *{ "id" => "y" }
      SLIM
    end

    it 'raises an error at render time' do
      expect { subject }.to raise_error(RuntimeError)
    end
  end

  context 'with splat attribute and boolean sibling attribute in html format' do
    before do
      template_options[:format] = :html
    end

    let(:source) do
      <<~SLIM
        div(*{ "k" => "v" } disabled)
      SLIM
    end

    it 'returns expected HTML' do
      is_expected.to eq(
        '<div disabled k="v"></div>'
      )
    end
  end

  context 'with splat attribute with html_safe value' do
    before do
      template_options[:use_html_safe] = true
      allow_any_instance_of(String).to receive(:html_safe?).and_return(true)
    end

    let(:source) do
      <<~SLIM
        div *{ "title" => "a&b" }
      SLIM
    end

    it 'returns expected HTML' do
      is_expected.to eq(
        '<div title="a&b"></div>'
      )
    end
  end

  context 'with splat attribute with html_safe value and disabled use_html_safe option' do
    before do
      template_options[:use_html_safe] = false
      allow_any_instance_of(String).to receive(:html_safe?).and_return(true)
    end

    let(:source) do
      <<~SLIM
        div *{ "title" => "a&b" }
      SLIM
    end

    it 'returns expected HTML' do
      is_expected.to eq(
        '<div title="a&amp;b"></div>'
      )
    end
  end

  context 'with preamble and postamble options' do
    before do
      template_options[:preamble] = '1'
      template_options[:postamble] = '3'
    end

    let(:source) do
      <<~SLIM
        | 2
      SLIM
    end

    it 'returns expected HTML' do
      is_expected.to eq(
        '123'
      )
    end
  end
end
