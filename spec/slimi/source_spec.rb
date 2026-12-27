# frozen_string_literal: true

RSpec.describe Slimi::Source do
  it 'shares frozen text and snapshots mutable text' do
    input = +'日本'
    source = described_class.new(input)
    input.clear
    expect(source.text).to be_frozen
    expect(source.location.slice).to eq('日本')
    expect(described_class.new(source.text).text).to equal(source.text)
    expect(source.find_encoding_error).to be_nil
    expect { described_class.new(nil) }.to raise_error(ArgumentError)
  end

  it 'locates the first invalid byte after valid multibyte text' do
    error = described_class.new("あ\xFF\xFE").find_encoding_error
    expect(error.location).to have_attributes(start_byte_offset: 3, end_byte_offset: 4, start_character_column: 1)
    expect(error.message).to eq('invalid UTF-8 character')
  end

  it 'reports incompatible encodings at the start' do
    error = described_class.new('p'.encode('UTF-16LE')).find_encoding_error
    expect(error.location).to have_attributes(start_byte_offset: 0, byte_length: 0)
    expect(error.message).to eq('unsupported encoding UTF-16LE')
  end
end
