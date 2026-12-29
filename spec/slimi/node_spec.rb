# frozen_string_literal: true

require_relative '../support/tree_dump'

RSpec.describe Slimi::Node do
  include TreeDump

  let(:location) do
    Slimi::Source.new(<<~'SLIM').location
      - if true
        p title=1+2 日本#{1+2}
      / comment
      - else
        p= 3+4
    SLIM
  end

  let(:attribute) do
    Slimi::AttributeNode.new(span(14...23), name: 'title', name_location: span(14...19),
                                            operator_location: span(19...20), value: Slimi::RubyExpressionNode.new(span(20...23)))
  end

  let(:text) do
    interpolation = Slimi::InterpolationNode.new(span(30...36), content_location: span(32...35),
                                                                operator_location: span(30...32), escape: true)
    Slimi::InterpolatedTextNode.new(span(24...36), [Slimi::TextNode.new(span(24...30)), interpolation])
  end

  let(:document) do
    tag = Slimi::TagNode.new(span(12...23), [text], name: 'p', name_location: span(12...13), attributes: [attribute])
    output = Slimi::OutputNode.new(span(57...62), [], operator_location: span(57...58), content_location: span(59...62), escape: true)
    fallback = Slimi::TagNode.new(span(56...57), [output], name: 'p', name_location: span(56...57))
    Slimi::Document.new(location, [
                          Slimi::ControlNode.new(span(0...9), [tag], operator_location: span(0...1), content_location: span(2...9)),
                          Slimi::SlimCommentNode.new(span(37...46)),
                          Slimi::ControlNode.new(span(47...53), [fallback], operator_location: span(47...48), content_location: span(49...53))
                        ])
  end

  def span(range)
    location.byte_subrange(range)
  end

  it 'visits attributes before content and preserves sibling order' do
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
    expect(document.children).to eq(document.body)
    expect(document.each_child(type: Slimi::RubyNode).to_a).to eq(document.body.values_at(0, 2))
    expect(document.each_child(&:slice)).to equal(document)
    expect(document.each_descendant(&:slice)).to equal(document)
    expect(document.body).to be_frozen
    expect(document.each_descendant).to all(be_frozen)
  end

  it 'visits each expression once through nonmatching ancestors' do
    nodes = document.each_descendant(type: Slimi::RubyNode).to_a
    expect(nodes.map(&:slice)).to eq(['- if true', '1+2', '#{1+2}', '- else', '= 3+4'])
    expect(nodes.map(&:ruby_source)).to eq(['if true', '1+2', '1+2', 'else', '3+4'])
    expect(nodes.map(&:operator)).to eq(['-', nil, '#{', '-', '='])
    locations = nodes.map(&:content_location)
    expect(locations.map { |part| part.start_character_offset...part.end_character_offset }).to eq([2...9, 20...23, 28...31, 45...49, 55...58])
    expect(locations.map { |part| part.start_byte_offset...part.end_byte_offset }).to eq([2...9, 20...23, 32...35, 49...53, 59...62])
  end

  it 'keeps generated Ruby separate from its original bytes' do
    source = Slimi::Source.new("ruby:\r\n  x = 1\r\n  x").location
    ruby = Slimi::EmbeddedRubyNode.new(source.byte_subrange(7..), ruby_source: "x = 1\nx")
    embedded = Slimi::EmbeddedNode.new(source.byte_subrange(0...5), [ruby], name: 'ruby')
    expect(embedded.each_descendant(type: Slimi::RubyNode).to_a).to eq([ruby])
    expect(ruby.content_location.slice).to eq("  x = 1\r\n  x")
    expect(ruby.ruby_source).to eq("x = 1\nx")
  end

  it 'walks quoted fragments and splats in attribute order' do
    source = Slimi::Source.new('p hidden a="b#{{x}}" *h').location
    hidden = Slimi::AttributeNode.new(source.byte_subrange(2...8), name: 'hidden')
    fragment = Slimi::TextNode.new(source.byte_subrange(12...13))
    expression = Slimi::InterpolationNode.new(source.byte_subrange(13...19), content_location: source.byte_subrange(16...17), escape: false)
    string = Slimi::InterpolatedStringNode.new(source.byte_subrange(11...20), [fragment, expression])
    value = Slimi::AttributeNode.new(source.byte_subrange(9...20), name: 'a', value: string)
    splat = Slimi::SplatNode.new(source.byte_subrange(21..), operator_location: source.byte_subrange(21...22), content_location: source.byte_subrange(22..))
    tag = Slimi::TagNode.new(source, [], name: 'p', attributes: [hidden, value, splat])
    expect(tag.each_descendant.to_a).to eq([hidden, value, string, fragment, expression, splat])
    expect(tag.each_descendant(type: Slimi::RubyNode).map(&:ruby_source)).to eq(%w[x h])
    expect(expression).not_to be_escape
    expect(string.content_location.slice).to eq('b#{{x}}')
    expect(hidden.value).to be_nil
  end
end
