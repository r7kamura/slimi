# frozen_string_literal: true

RSpec.describe Slimi::Node do
  let(:template) do
    "- if ok\n  = 名前\n= last\n"
  end

  let(:document) do
    Slimi.parse(template).document
  end

  it 'visits direct children in source order' do
    expect(document.children.map(&:class)).to eq([Slimi::ControlNode, Slimi::OutputNode])
    expect(document.each_child).to be_an(Enumerator)
    expect(document.each_child.to_a).to eq(document.children)
    expect(document.each_child(type: Slimi::OutputNode).to_a).to eq([document.children.last])
  end

  it 'visits descendants in preorder through nonmatching ancestors' do
    control, last = document.children
    nested = control.children.fetch(0)
    expect(document.each_descendant).to be_an(Enumerator)
    expect(document.each_descendant.to_a).to eq([control, nested, last])
    expect(document.each_descendant(type: Slimi::OutputNode).to_a).to eq([nested, last])
  end

  it 'returns the receiver when yielding matching nodes' do
    children = []
    descendants = []
    expect(document.each_child(type: Slimi::OutputNode) { |node| children << node }).to equal(document)
    expect(document.each_descendant(type: Slimi::OutputNode) { |node| descendants << node }).to equal(document)
    expect(children.map(&:ruby_source)).to eq(['last'])
    expect(descendants.map(&:ruby_source)).to eq(%w[名前 last])
  end

  it 'locates the original Ruby independently of its operator' do
    nodes = document.each_descendant(type: Slimi::RubyNode).to_a
    expect(nodes.map(&:operator)).to eq(%w[- = =])
    expect(nodes.map { |node| node.operator_location.slice }).to eq(%w[- = =])
    expect(nodes.map(&:slice)).to eq(['- if ok', '= 名前', '= last'])
    locations = nodes.map(&:content_location)
    expect(locations.map(&:slice)).to eq(['if ok', '名前', 'last'])
    expect(locations.map { |location| location.start_character_offset...location.end_character_offset })
      .to eq([2...7, 12...14, 17...21])
    expect(locations.map { |location| location.start_byte_offset...location.end_byte_offset })
      .to eq([2...7, 12...18, 21...25])
  end
end
