# frozen_string_literal: true

RSpec.describe Slimi::Parser do
  def signature(node)
    location = node.location
    [node.class.name.delete_prefix('Slimi::'), location.start_byte_offset, location.end_byte_offset, *node.children.map { |child| signature(child) }]
  end

  let(:shortcut) do
    { '#' => { attr: 'id' }, '.' => { attr: 'class' }, '?' => { tag: 'p' } }
  end

  [
    ["p a\n", ['Document', 0, 4, ['TagNode', 0, 1, ['TextNode', 2, 3]]]],
    ["p\n", ['Document', 0, 2, ['TagNode', 0, 1]]],
    ["p\n  | a\n", ['Document', 0, 8, ['TagNode', 0, 1, ['TextNode', 4, 7]]]],
    ["p= 1\n", ['Document', 0, 5, ['TagNode', 0, 1, ['OutputNode', 1, 4]]]],
    ["p= [,\n]\n", ['Document', 0, 8, ['TagNode', 0, 1, ['OutputNode', 1, 7]]]],
    ["= label_tag :label, \n  \"Label\"\n", ['Document', 0, 31, ['OutputNode', 0, 30]]],
    ["li: a b\n", ['Document', 0, 8, ['TagNode', 0, 2, ['TagNode', 4, 5, ['TextNode', 6, 7]]]]],
    ["li: a{\n  href=\"c\"\n}\n", ['Document', 0, 20, ['TagNode', 0, 2, ['TagNode', 4, 19, ['AttributeNode', 9, 17, ['StringNode', 14, 17]]]]]],
    ["ul\n  li: a\n    | b\n", ['Document', 0, 19, ['TagNode', 0, 2, ['TagNode', 5, 7, ['TagNode', 9, 10, ['TextNode', 15, 18]]]]]],
    ["/! a\n", ['Document', 0, 5, ['HtmlCommentNode', 0, 3, ['TextNode', 3, 4]]]],
    ["/[if IE]\n", ['Document', 0, 9, ['HtmlCommentNode', 0, 8]]],
    ["/ a\n/ b\n  c\n    d\n", ['Document', 0, 18, ['SlimCommentNode', 0, 3], ['SlimCommentNode', 4, 17]]],
    ["/[a] b\n  c\np\n", ['Document', 0, 13, ['SlimCommentNode', 0, 10], ['TagNode', 11, 12]]],
    ["| a\n", ['Document', 0, 4, ['TextNode', 0, 3]]],
    ["' a\n", ['Document', 0, 4, ['TextNode', 0, 3]]],
    ["img /\n", ['Document', 0, 6, ['TagNode', 0, 5]]],
    ["<hr>\n", ['Document', 0, 5, ['TextNode', 0, 4]]],
    ["- 1\n", ['Document', 0, 4, ['ControlNode', 0, 3]]],
    ["= 1\n", ['Document', 0, 4, ['OutputNode', 0, 3]]],
    ["doctype html\n", ['Document', 0, 13, ['DoctypeNode', 0, 12]]],
    ["div class=a\n", ['Document', 0, 12, ['TagNode', 0, 11, ['AttributeNode', 4, 11, ['RubyExpressionNode', 10, 11]]]]],
    ['div class=a', ['Document', 0, 11, ['TagNode', 0, 11, ['AttributeNode', 4, 11, ['RubyExpressionNode', 10, 11]]]]],
    ["div class=a(b)\n", ['Document', 0, 15, ['TagNode', 0, 14, ['AttributeNode', 4, 14, ['RubyExpressionNode', 10, 14]]]]],
    ["div[\n  class=\"a\"\n]\n", ['Document', 0, 19, ['TagNode', 0, 18, ['AttributeNode', 7, 16, ['StringNode', 13, 16]]]]],
    ["div.a\n", ['Document', 0, 6, ['TagNode', 0, 5, ['ShorthandAttributeNode', 3, 5]]]],
    [".a\n", ['Document', 0, 3, ['TagNode', 0, 2, ['ShorthandAttributeNode', 0, 2]]]],
    ["?\n", ['Document', 0, 2, ['TagNode', 0, 1]]],
    ["?.a\n", ['Document', 0, 4, ['TagNode', 0, 3, ['ShorthandAttributeNode', 1, 3]]]],
    ["a href=\"http://example.com/\"\n", ['Document', 0, 29, ['TagNode', 0, 28, ['AttributeNode', 2, 28, ['StringNode', 7, 28]]]]],
    ["a[href=\"http://example.com/\"]\n", ['Document', 0, 30, ['TagNode', 0, 29, ['AttributeNode', 2, 28, ['StringNode', 7, 28]]]]],
    ["div a=\"{\#{\"b\"}}\"\n", ['Document', 0, 17, ['TagNode', 0, 16, ['AttributeNode', 4, 16, ['InterpolatedStringNode', 6, 16, ['TextNode', 7, 8], ['InterpolationNode', 8, 14], ['TextNode', 14, 15]]]]]],
    ["| \#{a}\n", ['Document', 0, 7, ['InterpolatedTextNode', 0, 6, ['InterpolationNode', 2, 6]]]],
    ["ruby:\n  1\n", ['Document', 0, 10, ['EmbeddedNode', 0, 5, ['EmbeddedRubyNode', 6, 9]]]],
    ["div\n  div\n    div\n\n  div\n", ['Document', 0, 25, ['TagNode', 0, 3, ['TagNode', 6, 9, ['TagNode', 14, 17]], ['TagNode', 21, 24]]]],
    ["javascript:\n  a\n\n  b\n", ['Document', 0, 21, ['EmbeddedNode', 0, 11, ['TextNode', 12, 20]]]],
    ["ruby:\n  a\n  ", ['Document', 0, 12, ['EmbeddedNode', 0, 5, ['EmbeddedRubyNode', 6, 9]]]],
    ["- a\r\n", ['Document', 0, 5, ['ControlNode', 0, 3]]],
    ["\r\n\r\n", ['Document', 0, 4]],
    ["div *foo\n", ['Document', 0, 9, ['TagNode', 0, 8, ['SplatNode', 4, 8]]]],
    ["div *{ \"a\" => \"b\" }\n", ['Document', 0, 20, ['TagNode', 0, 19, ['SplatNode', 4, 19]]]],
    ["div.static *foo id=\"x\"\n", ['Document', 0, 23, ['TagNode', 0, 22, ['ShorthandAttributeNode', 3, 10], ['SplatNode', 11, 15], ['AttributeNode', 16, 22, ['StringNode', 19, 22]]]]],
    ['p.赤<>[a="#{x}" *h]: b', ['Document', 0, 23, ['TagNode', 0, 20, ['ShorthandAttributeNode', 1, 5], ['AttributeNode', 8, 16, ['InterpolatedStringNode', 10, 16, ['InterpolationNode', 11, 15]]], ['SplatNode', 17, 19], ['TagNode', 22, 23]]]],
    ["div(*foo id=\"x\")\n", ['Document', 0, 17, ['TagNode', 0, 16, ['SplatNode', 4, 8], ['AttributeNode', 9, 15, ['StringNode', 12, 15]]]]]
  ].each do |source, expected|
    it "preserves the node types and byte ranges for #{source.inspect}" do
      result = described_class.new(source, shortcut:).parse
      expect(result.errors).to be_empty
      expect(signature(result.document)).to eq(expected)
      expect(result.document.body.first.name).to eq('p') if source.start_with?('?')
    end
  end

  it 'locates an unclosed Ruby attribute before the final CRLF' do
    error = described_class.new("p.赤[\r\n  a=(foo\r\n", filename: 'a.slim').parse.errors.fetch(0)

    expect(error.error_class).to eq(Slimi::Errors::RubyAttributeClosingDelimiterNotFoundError)
    expect(error.message).to eq('a.slim: Unclosed Ruby expression')
    expect(error.location.start_byte_offset).to eq(16)
    expect(error.location.end_byte_offset).to eq(16)
  end
end
