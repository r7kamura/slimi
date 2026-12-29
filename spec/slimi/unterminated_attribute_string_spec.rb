# frozen_string_literal: true

require 'slim'

RSpec.describe Slimi, '.parse' do # rubocop:disable RSpec/SpecFilePathFormat
  ['"', "'"].each do |quote|
    [
      "\np\n  img(src=#{quote}img.jpg",
      "p a=#{quote}",
      "p a=#{quote}oops",
      "p a=#{quote}あ\n続き"
    ].product(['', "\n", "\r\n", "\n\n"]).each do |body, ending|
      source = body + ending

      it "matches Slim's error position for #{source.inspect}" do
        result = described_class.parse(source)
        expect(result).not_to be_success
        diagnostic = result.errors.fetch(0)
        location = diagnostic.location
        expect(diagnostic.message).to eq('Unclosed attribute string')
        expect { Slim::Parser.new.call(source) }.to raise_error(Slim::Parser::SyntaxError) { |error|
          expect(location.start_line).to eq(error.lineno)
          expect(location.start_character_column).to eq(error.column)
        }
        expect(location.start_byte_offset).to eq(body.bytesize - body.lines.last.bytesize)
        expect(location.byte_length).to eq(0)
      end
    end
  end
end
