# frozen_string_literal: true

require 'slim'
require 'slimi/compiler'

RSpec.describe Slimi::Compiler do
  def helper
    "[#{yield}#{yield}]"
  end

  describe '#call' do
    [
      "- items.each do |item|\n  p= item",
      "p==> helper do\n  p Hello",
      "= helper do\n  p Hello",
      "== helper\n  = helper do\n    em= '<&>'\np after",
      "= unless false\n  strong hello",
      "= if false\n  = raise\np after",
      "- case 2\n- when 1\n  = raise\n- when 2\n  - unless false\n    p yes\n- else\n  = raise\np after",
      "- case 'a'\n  - when 'b'\n    = raise\n  - else\n    p ok\np after",
      "- case [1]\n- in [number]\n  = number",
      "- items.each do |item|\n  - if item.empty?\n    - next\n  - elsif item == '<'\n    = item\n  - else\n    == item\np after",
      "- for item in items\n  = item",
      "- while items.any?\n  = items.shift",
      "- until items.empty?\n  = items.pop",
      "- begin\n  - raise 'oops'\n- rescue => error\n  = error.message\n- ensure\n  p done",
      "- _slimi_buffer = 1\n- _slimi1_attributes = 2\n- items.each do |_slimi2_tag_1|\n  *{tag: :i} = _slimi2_tag_1",
      "== helper do\n  - _slimi_capture_0 = '<'\n  = _slimi_capture_0",
      "- _slimi_result_0 = 'a'\n= helper\n  = _slimi_result_0",
      "- 2.times do\n  - case true\n  - when true\n    == helper\n      p ok\np after"
    ].each do |source|
      it "matches Slim for #{source.inspect}" do
        items = ['', '<', '&']
        expected = Slim::Template.new { source }.render(self, items: items.dup)
        expect(eval(Slimi::Engine.new.call(source), binding)).to eq(expected)
      end
    end

    it 'evaluates the helper once and starts a fresh buffer for each yield' do
      source = "== helpers.shift.call do\n  = values.shift"
      helpers = [->(&block) { [block.call, block.call].join('/') }]
      values = %w[< & unused]
      expected = Slim::Template.new { source }.render(self, helpers: helpers.dup, values: values.dup)
      expect(eval(Slimi::Engine.new.call(source), binding)).to eq(expected).and eq('&lt;/&amp;')
      expect(helpers).to be_empty
      expect(values).to eq(['unused'])
    end

    it 'writes directly to the outer buffer when capture is disabled' do
      source = "== helpers.first.call do\n  p hello"
      helpers = [lambda do |&block|
        block.call
        'done'
      end]
      expected = Slim::Template.new(disable_capture: true) { source }.render(self, helpers:)
      expect(eval(Slimi::Engine.new(disable_capture: true).call(source), binding)).to eq(expected)
    end

    it 'only evaluates the selected expressions once per iteration' do
      source = "- 2.times\n  - case values.shift\n  - when 1\n    = values.shift\n  - else\n    == values.shift"
      values = [1, '<', 2, '&', 'unused']
      reference = values.dup
      expected = Slim::Template.new { source }.render(self, values: reference)
      expect(eval(Slimi::Engine.new.call(source), binding)).to eq(expected).and eq('&lt;&')
      expect(values).to eq(reference).and eq(['unused'])
    end

    it 'points at an orphan branch nested under a loop' do
      source = "p 日本語\n- 2.times\n  - else\n    p no"
      expect { described_class.new.call(source) }.to raise_error(Slimi::UnsupportedFeatureError) do |error|
        expect(error.location.start_line).to eq(3)
        expect(error.location.start_byte_column).to eq(2)
        expect(error.location.slice).to eq('- else')
      end
    end
  end
end
