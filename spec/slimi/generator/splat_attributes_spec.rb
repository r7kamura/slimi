# frozen_string_literal: true

require 'slimi/generator'
require 'slimi/errors'

RSpec.describe Slimi::Generator::SplatAttributes do
  subject(:attributes) do
    described_class.new
  end

  it 'renders collected attributes in name order by default' do
    attributes.static('b', '2')
    attributes.static('a', '1')
    expect(attributes.render(sort_attrs: true)).to eq(' a="1" b="2"')
    expect(attributes.render(sort_attrs: false)).to eq(' b="2" a="1"')
  end

  it 'merges class values in insertion order' do
    attributes.static('class', 'a')
    attributes.code('class', true, 'b')
    attributes.splat(class: %w[c d])
    expect(attributes.render(sort_attrs: false)).to eq(' class="a b c d"')
  end

  it 'keeps empty class fragments that come from static values' do
    attributes.static('class', '')
    attributes.code('class', true, 'b')
    expect(attributes.render(sort_attrs: false)).to eq(' class=" b"')
  end

  it 'joins splat class arrays without dropping empty items' do
    attributes.splat(class: ['a', nil, '', 'b'])
    expect(attributes.render(sort_attrs: true)).to eq(' class="a   b"')
  end

  it 'omits nil and false values except merged class names' do
    attributes.code('id', true, nil)
    attributes.code('disabled', true, false)
    attributes.code('class', true, false)
    expect(attributes.render(sort_attrs: true)).to eq(' class="false"')
  end

  it 'expands data hashes and always escapes splat values' do
    attributes.splat('data' => { 'foo' => '<x>' }, 'title' => '<y>')
    expect(attributes.render(sort_attrs: true)).to eq(' data-foo="&lt;x&gt;" title="&lt;y&gt;"')
  end

  it 'raises when the same id is stored twice' do
    attributes.static('id', 'a')
    expect { attributes.splat(id: 'b') }.to raise_error(Slimi::Errors::MultipleAttributesError, 'Multiple id attributes specified')
  end
end
