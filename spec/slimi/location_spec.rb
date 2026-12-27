# frozen_string_literal: true

RSpec.describe Slimi::Location do
  it 'preserves CRLF and counts Japanese characters separately from bytes' do
    location = Slimi::Source.new("p 日本\r\np \#{name}").location
    name = location.byte_subrange(14...18)
    expect(name).to be_frozen
    expect(name.slice).to eq('name')
    expect(name).to have_attributes(start_line: 2, end_line: 2, start_character_column: 4, end_character_column: 8,
                                    start_character_offset: 10, end_character_offset: 14, start_byte_column: 4, end_byte_column: 8)
    expect(location.byte_subrange(2...8)).to have_attributes(byte_length: 6, character_length: 2, end_character_column: 4, end_byte_column: 8)
    expect(location.byte_subrange(8...10).slice).to eq("\r\n")
  end

  it 'retains the BOM and supports relative ranges and empty EOF locations' do
    location = Slimi::Source.new("\uFEFFp OK\n").location
    tag = location.byte_subrange(3..-2)
    expect(tag).to have_attributes(slice: 'p OK', start_byte_offset: 3, start_character_offset: 1)
    expect(tag.byte_subrange(-2..).slice).to eq('OK')
    expect(location.byte_subrange(8...8)).to have_attributes(slice: '', start_line: 2, start_character_column: 0)
    expect { tag.byte_subrange(0..4) }.to raise_error(RangeError)
    expect { tag.byte_subrange(2...1) }.to raise_error(RangeError)
    expect { tag.byte_subrange(-5..) }.to raise_error(RangeError)
  end
end
