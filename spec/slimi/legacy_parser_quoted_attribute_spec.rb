# frozen_string_literal: true

RSpec.describe Slimi::LegacyParser do
  describe '#call' do
    [
      ['p a="', 1, 6],
      ["p a='", 1, 6],
      ["\np\n  img(src=\"img.jpg\n", 3, 20],
      ["\np\n  img(src='img.jpg\n", 3, 20]
    ].each do |source, line_number, column|
      it "reports the end of input for #{source.inspect}" do
        expect { described_class.new.call(source) }.to raise_error(Slimi::Errors::UnexpectedEosError) { |error|
          expect(error.line_number).to eq(line_number)
          expect(error.column).to eq(column)
        }
      end
    end
  end
end
