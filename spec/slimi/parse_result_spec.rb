# frozen_string_literal: true

RSpec.describe Slimi::ParseResult do
  let(:document) do
    Slimi::Document.new(Slimi::Source.new('').location, [])
  end

  it 'represents a successful empty document' do
    result = described_class.new(document:, errors: [])
    expect(result).to be_success
    expect(result.document.children).to be_empty
    expect(result.errors).to be_frozen
  end

  it 'retains diagnostics with or without a partial document' do
    error = Slimi::Diagnostic.new(document.location, 'missing expression')
    result = described_class.new(errors: [error])
    expect(result).to be_frozen
    expect(result).not_to be_success
    expect(result.document).to be_nil
    expect(result.errors).to be_frozen
    expect(result.errors.first).to be_frozen
    expect(result.errors.first.location.slice).to eq('')
    expect(described_class.new(document:, errors: [error])).not_to be_success
  end
end
