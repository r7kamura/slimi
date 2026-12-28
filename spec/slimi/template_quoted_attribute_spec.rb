# frozen_string_literal: true

RSpec.describe Slimi::Template do
  describe '#prepare' do
    [
      ['p a="', 1, 0],
      ["p a='", 1, 0],
      ["\np\n  img(src=\"img.jpg\n", 3, 0],
      ["\np\n  img(src='img.jpg\n", 3, 0]
    ].each do |source, line_number, column|
      it "reports the start of the last line for #{source.inspect}" do
        expect { described_class.new { source } }.to raise_error(Slimi::Parser::SyntaxError) { |error|
          expect(error.line_number).to eq(line_number)
          expect(error.column).to eq(column)
        }
      end
    end
  end
end
