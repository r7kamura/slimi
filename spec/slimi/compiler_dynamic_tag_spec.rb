# frozen_string_literal: true

require 'slim'
require 'slimi/compiler'

RSpec.describe Slimi::Compiler do
  describe '#call' do
    [
      '*{} hi',
      "*{tag: :span}\n  - thing = 42\n= defined?(thing) ? thing : 0",
      "- thing = 1\n*{tag: :span}\n  - thing = 42\n= thing",
      "*{tag: :span} id=(thing = 42)\n= thing",
      "*{tag: :section}\n  *{tag: :span} = (thing = 42)\n  = defined?(thing) ? thing : 0",
      '*{tag: :span} = (_slimi_tag_1 = "hi")',
      '*{tag: :span} _slimi_buffer',
      "*{tag: :section} id=1\n  *{tag: :span} *{title: 2} = (_slimi1_tag_2 = _slimi_tag_1 = 'hi')",
      '*{tag: "span", id: 1} hi',
      '*{"tag" => "strong"} = 1',
      '*{tag: ""} hi',
      '*{tag: :br}',
      '*{tag: :br} /',
      '*{id: 1} *{tag: :span} class="a" hi',
      "*{tag: :section}\n  *{tag: :span} hi",
      '.a *{tag: :span}',
      'p *{tag: :span}'
    ].each do |source|
      it "matches Slim for #{source.inspect}" do
        expect(eval(described_class.new.call(source))).to eq(Slim::Template.new { source }.render)
      end
    end

    it 'evaluates the tag and attributes once in source order' do
      values = [{ tag: :span }, 1]
      expect(eval(described_class.new.call('*values.shift id=values.shift hi'), binding)).to eq('<span id="1">hi</span>')
      expect(values).to be_empty
    end
  end
end
