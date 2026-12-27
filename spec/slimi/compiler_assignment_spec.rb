# frozen_string_literal: true

require 'slim'
require 'slimi/compiler'

RSpec.describe Slimi::Compiler do
  describe '#call' do
    [
      "- cond=nil\noption selected=nil Text\noption selected=cond Text2\n",
      '- value = nil',
      "- value = '<&>'\np title=value = value",
      "- value = '_slimi_buffer'\np= value",
      "- value = \"_slimi_attributes\"\np= value",
      "- value = :_slimi_buffer\np= value",
      "- a = (b = 1)\np= a",
      "- a = ('oops' in b)\np= a",
      "- a = (1 in Integer)\np= a",
      "- a = (for b in ['oops']; b; end)\np= a",
      "- a = (begin; raise 'oops'; rescue => e; e.message; end)\np= a"
    ].each do |source|
      it "matches Slim for #{source.inspect}" do
        expect(eval(described_class.new.call(source))).to eq(Slim::Template.new { source }.render)
      end
    end

    {
      "- value = values.shift\np= value\np= value" => 1,
      "- if false\n  - value = values.shift\np= value" => 0,
      "- if true\n  - value = values.shift\np= value" => 1
    }.each do |source, count|
      it "matches Slim and evaluates the right side #{count} times for #{source.inspect}" do
        values = %w[first second]
        reference = values.dup
        expected = Slim::Template.new { source }.render(self, values: reference)
        expect(eval(described_class.new.call(source), binding)).to eq(expected)
        expect(values).to eq(reference)
        expect(values.size).to eq(2 - count)
      end
    end

    [
      '- @value = 1',
      '- Value = 1',
      '- _slimi_attributes = 1',
      '- _slimi_buffer = 1',
      '- item.value = 1',
      '- items[0] = 1',
      '- value += 1',
      '- value =',
      "- value = 1\n  p child",
      '- value = 1 if enabled',
      '- value = 1, 2',
      '- value = 1; run',
      '- value = other = 1',
      '- value == 1',
      '- value =~ /a/',
      '- value, other = pair',
      "- a = (_slimi_buffer = 'oops')\np= a",
      '- a = (_slimi_attributes = {})',
      '- a = [_slimi_buffer = 1]',
      '- a = {x: (_slimi_buffer = 1)}',
      '- a = foo(_slimi_buffer = 1)',
      '- a = (_slimi_buffer += 1)',
      '- a = (_slimi_buffer, b = 1, 2)',
      '- a = "#{_slimi_buffer = 1}"',
      "- a = ('oops' in _slimi_buffer)\np= a",
      "- a = (['oops'] in [_slimi_buffer])",
      "- a = ({x: 'oops'} in {x: _slimi_buffer})",
      "- a = ('oops' in String => _slimi_buffer)",
      "- a = ('oops' in _slimi_attributes)",
      "- a = (for _slimi_buffer in ['oops']; end)\np= a",
      '- a = (for _slimi_attributes in [{}]; end)',
      "- a = (for a, _slimi_buffer in [[1, 'oops']]; end)",
      '- a = (for *_slimi_buffer in [[1]]; end)',
      "- a = (begin; raise 'oops'; rescue => _slimi_buffer; end)",
      '- a = (begin; 1; rescue StandardError => _slimi_attributes; end)',
      '- a = (case 1; in _slimi_buffer; true; end)'
    ].each do |source|
      it "rejects #{source.inspect} during compilation" do
        expect { described_class.new.call(source) }.to raise_error(Slimi::UnsupportedFeatureError, /control statement at line 1/)
      end
    end
  end
end
