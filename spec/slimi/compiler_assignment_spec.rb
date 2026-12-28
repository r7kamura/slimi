# frozen_string_literal: true

require 'slim'
require 'slimi/compiler'

RSpec.describe Slimi::Compiler do
  describe '#call' do
    [
      "- cond=nil\noption selected=nil Text\noption selected=cond Text2\n",
      "- @name = 1\np= @name",
      "- a ||= 1\np= a",
      "- x, y = [1, 2]\np= x\np= y",
      "- x, @y = 1, 2\np= x\np= @y",
      "p before\n- _slimi_buffer ||= 1\n- x, _slimi1_buffer = [2, 3]\np= _slimi_buffer + x + _slimi1_buffer",
      '- value = nil',
      "- value = '<&>'\np title=value = value",
      "- value = '_slimi_buffer'\np= value",
      "- value = \"_slimi_attributes\"\np= value",
      "- value = :_slimi_buffer\np= value",
      "- a = (b = 1)\np= a",
      "- a = ('oops' in b)\np= a",
      "- a = (1 in Integer)\np= a",
      "- a = (for b in ['oops']; b; end)\np= a",
      "- a = (begin; raise 'oops'; rescue => e; e.message; end)\np= a",
      "- a = ({_slimi_buffer: 'oops'} in {_slimi_buffer:})\np= a",
      "- a = ({_slimi_attributes: 1} in {_slimi_attributes:})\np= _slimi_attributes",
      "- a = ({_slimi_buffer: 1} in {_slimi_buffer: b})\np= b",
      "- a = [1].map { |_slimi_buffer| _slimi_buffer }.first\np= a",
      "- a = [1].map { _slimi_buffer = 'oops' }.first\np= a",
      "- a = (/(?<_slimi_buffer>oops)/ =~ 'oops')\np= a",
      "- a = 'x'\n- if (_slimi_buffer = a)\n  p= a",
      "p= (_slimi_buffer = 'oops')",
      "p title=(_slimi_attributes='x') id=('y') hi",
      "- _slimi_buffer = 1\n- _slimi1_buffer = 2\np= _slimi_buffer + _slimi1_buffer",
      "- a = { _slimi_buffer: 1 }\np= a.size",
      "- a = [1].map { |x; _slimi_buffer| _slimi_buffer = x }.first\np= a",
      "- _slimi_attributes = 1\np data={id: 2} = _slimi_attributes",
      "- _slimi_buffer = 1\np= _slimi_buffer",
      "- a = (_slimi_buffer = 'oops')\np= a",
      "- a = (_slimi_attributes = {})\np= a",
      "- a = [_slimi_buffer = 1]\np= a",
      "- a = {x: (_slimi_buffer = 1)}\np= a",
      "- a = Integer(_slimi_buffer = 1)\np= a",
      "- _slimi_buffer = 1\n- a = (_slimi_buffer += 1)\np= a",
      "- a = (_slimi_buffer, b = 1, 2)\np= a",
      "- a = \"\#{_slimi_buffer = 1}\"\np= a",
      "- a = ('oops' in _slimi_buffer)\np= a",
      "- a = (['oops'] in [_slimi_buffer])\np= _slimi_buffer",
      "- a = ({x: 'oops'} in {x: _slimi_buffer})\np= _slimi_buffer",
      "- a = ('oops' in String => _slimi_buffer)\np= _slimi_buffer",
      "- a = ('oops' in _slimi_attributes)\np= _slimi_attributes",
      "- a = (for _slimi_buffer in ['oops']; end)\np= a",
      "- a = (for _slimi_attributes in [{}]; end)\np= _slimi_attributes",
      "- a = (for a, _slimi_buffer in [[1, 'oops']]; end)\np= _slimi_buffer",
      "- a = (for *_slimi_buffer in [[1]]; end)\np= _slimi_buffer",
      "- a = (begin; raise 'oops'; rescue => _slimi_buffer; end)\np= a",
      "- a = (begin; 1; rescue StandardError => _slimi_attributes; end)\np= a",
      "- a = (case 1; in _slimi_buffer; true; end)\np= a",
      'p data=(_slimi_attributes={id: 1}) hi'
    ].each do |source|
      it "matches Slim for #{source.inspect}" do
        expect(eval(described_class.new.call(source))).to eq(Slim::Template.new { source }.render)
      end
    end

    {
      "- @name = values.shift\np= @name\np= @name" => 1,
      "- a ||= values.shift\n- a ||= values.shift\np= a" => 1,
      "- a = false\n- a &&= values.shift\np= a" => 0,
      "- @name = true\n- @name &&= values.shift\np= @name" => 1,
      "- x, y = values.shift.chars\np= x\np= y" => 1,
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
      '- @value += 1',
      '- Value = 1',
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
      '- item.value ||= 1',
      '- value, items[0] = pair'
    ].each do |source|
      it "rejects #{source.inspect} during compilation" do
        expect { described_class.new.call(source) }.to raise_error(Slimi::UnsupportedFeatureError, /control statement at line 1/)
      end
    end
  end
end
