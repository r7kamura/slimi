# frozen_string_literal: true

require_relative 'support/tree_dump'

RSpec.describe Slimi, '.parse' do
  include TreeDump

  def parse(source, **options)
    result = described_class.parse(source, **options)
    expect(result.errors.map(&:message)).to be_empty
    result.document
  end

  it 'returns a document for empty input and rejects non-strings' do
    expect(parse('').children).to be_empty
    expect(parse(" \r\n\t").children).to be_empty
    expect { described_class.parse(nil) }.to raise_error(ArgumentError)
  end

  it 'returns a document without evaluating Ruby' do
    result = described_class.parse('p = raise "unexpected evaluation"')
    expect(result).to be_a(Slimi::ParseResult)
    expect(result).to be_success
    expect(result.document).to be_a(Slimi::Document)
    expect(result.errors).to be_empty
  end

  it 'rejects unknown keywords before parsing' do
    expect { described_class.parse('$', tab_size: 2) }.to raise_error(ArgumentError)
  end

  it 'uses shared parser settings only when passed explicitly to parse and compile' do
    options = Slimi::Parser.options
    expect(options).to include(
      attr_list_delims: { '(' => ')', '[' => ']', '{' => '}' },
      shortcut: { '#' => { attr: 'id' }, '.' => { attr: 'class' } },
      tabsize: 4
    )
    original = options.fetch(:shortcut)
    options[:shortcut] = { '.' => { attr: 'role' } }
    expect(parse('.item').body.first.attributes.first.name).to eq('class')
    expect(parse('.item', **options).body.first.attributes.first.name).to eq('role')
    expect(eval(described_class.compile('.item'))).to eq('<div class="item"></div>')
    expect(eval(described_class.compile('.item', **options))).to eq('<div role="item"></div>')
    expect(Slimi::Template.new { '.item' }.render).to eq('<div role="item"></div>')
  ensure
    options[:shortcut] = original if original
  end

  it 'keeps byte offsets and columns in the original indentation' do
    parent = parse("div\n\tp a\n \tp#\n", tabsize: 2).body.first
    sibling = parent.body.fetch(1)
    expect(sibling.location).to have_attributes(start_byte_offset: 11, start_line: 3, start_character_column: 2)
    expect(sibling.attributes.first.location).to have_attributes(start_byte_offset: 12, end_byte_offset: 13, slice: '#')
  end

  it 'retains sibling branches, comments and distinct occurrences of the same expression' do
    document = parse(<<~'SLIM')
      - if true
        p title=1+2 日本#{1+2}
      / comment
      - else
        p= 3+4
    SLIM
    expect(dump_tree(document)).to eq(<<~'TREE')
      Document
        Control "- if true"
          Tag "p"
            Attribute "title"
              RubyExpression "1+2"
            InterpolatedText "日本\#{1+2}"
              Text "日本"
              Interpolation "\#{1+2}"
        SlimComment "/ comment"
        Control "- else"
          Tag "p"
            Output "= 3+4"
    TREE
    nodes = document.each_descendant(type: Slimi::RubyNode).to_a
    expect(nodes.map(&:ruby_source)).to eq(['if true', '1+2', '1+2', 'else', '3+4'])
    expect(nodes.map { |node| node.content_location.start_byte_offset }).to eq([2, 20, 32, 49, 59])
    expect(nodes.first.slice).to eq('- if true')
  end

  it 'preserves all three splats on an implicit div' do
    document = parse('*{a: 1, b: 2} *[[:c, 3], [:d, 4]] *[[:e, 5], [:f, 6]] This is my title')
    tag = document.body.first
    expect(tag.name).to eq('div')
    expect(tag.name_location).to be_nil
    expect(tag.attributes.size).to eq(3)
    expect(tag.attributes).to all(be_a(Slimi::SplatNode))
    expect(document.each_descendant(type: Slimi::RubyExpressionNode).map do |node|
      location = node.content_location
      [node.ruby_source, location.start_byte_offset...location.end_byte_offset]
    end).to eq(
      [
        ['{a: 1, b: 2}', 1...13],
        ['[[:c, 3], [:d, 4]]', 15...33],
        ['[[:e, 5], [:f, 6]]', 35...53]
      ]
    )
    expect(tag.body.first.slice).to eq('This is my title')
  end

  it 'uses the default tag for leading splats and shortcuts unless a tag is explicit' do
    implicit, explicit, shorthand = parse("*attrs\ndiv *attrs\n.card#main *attrs", default_tag: 'aside').body
    expect(implicit.name).to eq('aside')
    expect(explicit.name_location.slice).to eq('div')
    expect(shorthand.name).to eq('aside')
    expect(shorthand.attributes.map(&:slice)).to eq(['.card', '#main', '*attrs'])
  end

  it 'rejects missing, separated and unterminated leading splat expressions' do
    ['*', '* attrs', '*{'].each do |source|
      expect(described_class.parse(source)).not_to be_success
    end
  end

  it 'skips a leading UTF-8 BOM without rewriting the document' do
    source = "\uFEFFp OK"
    document = parse(source)
    expect(document.slice).to eq(source)
    expect(document.body.first.location.start_byte_offset).to eq(3)
    expect(document.body.first.location.start_character_offset).to eq(1)
  end

  it 'counts both bytes of CRLF and tracks character offsets independently' do
    document = parse("p 日本\r\np \#{name}")
    location = document.each_descendant(type: Slimi::RubyNode).first.content_location
    expect([location.start_character_offset, location.end_character_offset]).to eq([10, 14])
    expect([location.start_byte_offset, location.end_byte_offset]).to eq([14, 18])
    expect([location.start_line, location.start_character_column]).to eq([2, 4])
  end

  it 'preserves whitespace controls and excludes trailing spaces from continued Ruby' do
    output = parse("==<> call a,\r\n  b  \r\n  p Hi").body.first
    expect(output.operator).to eq('==')
    expect(output).not_to be_escape
    expect(output.whitespace_control_location.slice).to eq('<>')
    expect(output.ruby_source).to eq("call a,\r\n  b")
    expect(output.body.first.name).to eq('p')
  end

  it 'parses multiline attributes before inline content' do
    tag = parse(<<~'SLIM').body.first
      a#top.link<>(
        disabled
        title="日本#{user.name}"
        href==(url_for(
          user))
        *attrs
      ) Read
    SLIM
    id, style, disabled, title, href, splat = tag.attributes
    expect([id.value, style.value]).to eq(%w[top link])
    expect(disabled.value).to be_nil
    expect(title.value).to be_a(Slimi::InterpolatedStringNode)
    expect(title.value.body.map(&:slice)).to eq(['日本', '#{user.name}'])
    expect(href).not_to be_escape
    expect(href.value.slice).to eq("(url_for(\n    user))")
    expect(splat.ruby_source).to eq('attrs')
    expect(tag.slice).to end_with(')')
    expect(tag.body.first.slice).to eq('Read')
  end

  it 'distinguishes literal markers, nested braces and unescaped interpolation' do
    text = parse('| \#{literal} #{{f({ a: "}" })}}!').body.first
    expect(text.operator).to eq('|')
    expect(text.body.map(&:slice)).to eq(['\#{literal} ', '#{{f({ a: "}" })}}', '!'])
    expect(text.body[1]).not_to be_escape
    expect(text.body[1].ruby_source).to eq('f({ a: "}" })')
  end

  it 'retains expansion and implicit tag settings' do
    tag = parse('.box: br/', default_tag: 'section').body.first
    expect(tag).to be_implicit
    expect(tag.name).to eq('section')
    expect(tag.slice).to eq('.box')
    expect(tag.body.first).to be_self_closing
  end

  it 'skips comment bodies and preserves HTML comments and embedded Ruby' do
    document = parse(<<~'SLIM')
      doctype html
      / ignored
        = hidden
      /! Hello #{user}
      /[if IE]
        br
      ruby:
        x = 1
      p Done
    SLIM
    expect(document.body.first.type).to eq('html')
    expect(document.body[3].condition).to eq('if IE')
    expect(document.each_descendant(type: Slimi::RubyNode).map(&:ruby_source)).to eq(['user', '  x = 1'])
    expect(document.body.last.slice).to eq('p')
  end

  it 'reports the offending line for an unmatched dedent' do
    result = described_class.parse("p\n  b\n i", filename: 'page.slim', file: 'old.slim')
    expect(result.document).to be_nil
    expect(result.errors.first.location.start_line).to eq(3)
    expect(result.errors.first.message).to include('page.slim')
  end

  ['p(', 'p a=(x'].each do |source|
    it "reports missing input at EOF for #{source.inspect}" do
      result = described_class.parse(source)
      expect(result).not_to be_success
      expect(result.errors.first.location.start_byte_offset).to eq(source.bytesize)
    end
  end

  it 'keeps a trailing incomplete interpolation literal without losing earlier Ruby' do
    source = 'p #{value} #{unfinished'
    document = parse(source)
    expect(document.each_descendant(type: Slimi::RubyNode).map(&:ruby_source)).to eq(['value'])
    expect(Slimi::Template.new { source }.render(nil, value: '<')).to eq('<p>&lt; #{unfinished</p>')
  end

  it 'keeps byte offsets in a JavaScript header and its body' do
    source = 'javascript[type="#{kind}"] id=(ignored): alert(#{name})'
    nodes = parse(source).each_descendant(type: Slimi::RubyNode)
    expect(nodes.map { |node| [node.ruby_source, node.content_location.start_byte_offset] }).to eq([['kind', 19], ['name', source.index('name')]])
  end

  it 'matches the longest of two custom shortcut markers' do
    tag = parse('@@news', shortcut: { '@' => { attr: :class }, '@@' => { attr: :id } }).body.first
    expect(tag.attributes.map(&:name)).to eq(['id'])
  end

  it 'respects custom markers and attribute delimiters' do
    tag = parse('@news!hidden!', shortcut: { '@' => { tag: 'aside', attr: :id } }, attr_list_delims: { '!' => '!' }).body.first
    expect(tag.name).to eq('aside')
    expect(tag.attributes.map(&:name)).to eq(%w[id hidden])
  end

  it 'preserves inline spaces beyond the separator and multiline text' do
    tag = parse("p   Hello\r\n    world\r\np Next").body.first
    expect(tag.body.first.content_location.slice).to eq("  Hello\r\n    world")
  end

  it 'preserves Ruby expressions and their byte ranges in JavaScript' do
    document = parse(<<~'SLIM')
      javascript:
        alert(#{name})
        alert("日本\#{literal}#{{value}}")
      = tail
    SLIM
    nodes = document.each_descendant(type: Slimi::RubyNode).to_a
    expect(nodes.map(&:ruby_source)).to eq(%w[name value tail])
    expect(nodes.map { |node| node.content_location.start_byte_offset...node.content_location.end_byte_offset }).to eq([22...26, 58...63, 70...74])
  end

  it 'keeps JavaScript attributes in the header and plain text in the body' do
    embedded = parse("javascript type=\"module\":\n  foo\n").body.first
    expect(embedded).to be_a(Slimi::EmbeddedNode)
    expect(embedded.slice).to eq('javascript type="module":')
    expect(embedded.name_location.slice).to eq('javascript')
    attribute = embedded.attributes.fetch(0)
    expect(attribute).to be_a(Slimi::AttributeNode)
    expect(attribute.name_location.slice).to eq('type')
    expect(attribute.value).to be_a(Slimi::StringNode)
    expect(attribute.value.slice).to eq('"module"')
    expect(embedded.body.first).to be_a(Slimi::TextNode)
    expect(embedded.body.first.slice).to eq('  foo')
  end

  it 'visits Ruby attributes before JavaScript interpolations' do
    document = parse(<<~'SLIM')
      javascript type="#{kind}" id=user:
        alert(#{name})
    SLIM
    nodes = document.each_descendant(type: Slimi::RubyNode).to_a
    expect(nodes.map(&:ruby_source)).to eq(%w[kind user name])
    expect(nodes.map { |node| node.content_location.start_byte_offset...node.content_location.end_byte_offset }).to eq([19...23, 29...33, 45...49])
  end

  it 'uses the final colon to start a JavaScript body' do
    expect(parse('javascript type="module": alert(#{name})').body.first.body.first.slice).to eq('alert(#{name})')
    expect(described_class.parse('javascript title="a: b"')).not_to be_success
  end

  it 'parses JavaScript attributes wrapped in delimiters as an embedded block' do
    embedded = parse('javascript[type="module"]: foo').body.first
    expect(embedded).to be_a(Slimi::EmbeddedNode)
    expect(embedded.slice).to eq('javascript[type="module"]:')
    expect(embedded.name_location.slice).to eq('javascript')
    attribute = embedded.attributes.fetch(0)
    expect(attribute.name_location.slice).to eq('type')
    expect(attribute.value.slice).to eq('"module"')
    expect(embedded.body.first.slice).to eq('foo')

    parenthesized = parse('javascript(type="module"): foo').body.first
    expect(parenthesized).to be_a(Slimi::EmbeddedNode)
    expect(parenthesized.slice).to eq('javascript(type="module"):')
    expect(parenthesized.body.first.slice).to eq('foo')
  end

  it 'requires complete attributes before the last colon' do
    expect(described_class.parse('javascript[title="a: b"]')).not_to be_success
    expect(described_class.parse('javascript(title="a: b")')).not_to be_success
    embedded = parse('javascript[title="a: b"]: foo').body.first
    expect(embedded).to be_a(Slimi::EmbeddedNode)
    expect(embedded.attributes.fetch(0).value.slice).to eq('"a: b"')
  end

  it 'visits Ruby attributes before interpolations in delimited JavaScript' do
    document = parse(<<~'SLIM')
      javascript[type="#{kind}"]:
        alert(#{name})
    SLIM
    nodes = document.each_descendant(type: Slimi::RubyNode).to_a
    expect(nodes.map(&:ruby_source)).to eq(%w[kind name])
    expect(nodes.map { |node| node.content_location.start_byte_offset...node.content_location.end_byte_offset }).to eq([19...23, 38...42])
  end

  it 'distinguishes a blank embedded block from its next sibling' do
    expect(parse("ruby:\np Next").body.map(&:slice)).to eq(['ruby:', 'p'])
  end

  it 'reports missing values and unknown indicators at the cursor' do
    expect(described_class.parse("p title=\n").errors.first.location.start_byte_offset).to eq(8)
    expect(described_class.parse('%p').errors.first.location.start_byte_offset).to eq(0)
  end

  it 'returns encoding diagnostics before scanning' do
    expect(described_class.parse("p \xFF").errors.first.location.start_byte_offset).to eq(2)
    expect(described_class.parse('p'.encode('UTF-16LE'))).not_to be_success
  end
end
