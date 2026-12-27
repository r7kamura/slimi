# frozen_string_literal: true

RSpec.describe Slimi::Parser do
  describe '#parse' do
    context 'when the attribute list has no closing delimiter' do
      [
        ["\np\n  img(src=\"img.jpg\" title={title}\n", 3, 33, 36],
        ['p(', 1, 2, 2],
        ["p(\n", 1, 2, 2],
        ["p(\n title=\"猫\"\r\n", 2, 10, 15]
      ].each do |source, line, column, offset|
        it "points to the end of the last line in #{source.inspect}" do
          location = described_class.new(source).parse.errors.fetch(0).location
          expect(location.start_line).to eq(line)
          expect(location.start_character_column).to eq(column)
          expect(location.start_byte_offset).to eq(offset)
          expect(location.end_byte_offset).to eq(offset)
        end
      end
    end
  end
end
