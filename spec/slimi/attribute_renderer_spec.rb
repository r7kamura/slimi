# frozen_string_literal: true

require 'slimi/attribute_renderer'
require 'slimi/generator'

RSpec.describe Slimi::AttributeRenderer do
  it 'keeps the constants used by previously compiled templates' do
    expect(Slimi::Generator::Attributes).to equal(described_class)
    expect(Slimi::Generator::SplatAttributes).to equal(described_class::SplatAttributes)
    expect(Slimi::Generator::DynamicTagAttributes).to equal(described_class::DynamicTagAttributes)
  end

  it 'sorts expanded names without changing insertion order' do
    attributes = described_class.new(hyphen_underscore_attrs: true)
    attributes.add('data', { user_info: { name: '<a>' } }, escape: true)
    attributes.add('aria', { hidden: true }, escape: true)
    expect(attributes.render(sort_attrs: true)).to eq(' aria-hidden="" data-user-info-name="&lt;a&gt;"')
    expect(attributes.render(sort_attrs: false)).to eq(' data-user-info-name="&lt;a&gt;" aria-hidden=""')
  end

  it 'rejects duplicate names after expansion' do
    attributes = described_class.new
    attributes.add('data-id', 1, escape: true)
    expect { attributes.add('data', { id: 2 }, escape: true) }.to raise_error(Slimi::Errors::MultipleAttributesError)
  end
end
