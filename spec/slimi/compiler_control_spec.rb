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

    [
      "- else\n  p orphan",
      "p Hello\n- 2.times\n  - else\n    p no",
      "= if true\n  | ok\n- else\n  | no",
      "\np\n  - test = 123\n    = 1",
      "\np\n  = 'Hello'\n    = 1",
      "ruby: a = { b: 1 }\n= a[:b]"
    ].each do |source|
      it "reports the Ruby syntax error while rendering #{source.inspect}" do
        reference = Slim::Template.new('view.slim') { source }
        template = Slimi::Template.new('view.slim') { source }
        expect { reference.render }.to raise_error(SyntaxError) do |error|
          expect { template.render }.to raise_error(SyntaxError, /\A#{Regexp.escape(error.message.split(':', 3).take(2).join(':'))}:/)
        end
      end
    end

    { "- if true\n  p hi\n- end" => Slimi::Errors::CompileError, '#alpha id="beta"' => Slimi::Errors::MultipleAttributesError }.each do |source, error|
      it "rejects #{source.inspect} before rendering" do
        expect { Slim::Template.new { source } }.to raise_error(Temple::FilterError)
        expect { Slimi::Template.new { source } }.to raise_error(error)
      end
    end

    it 'rejects a nested branch in a case output' do
      source = "= case 1\n  - when 1\n    | yes"
      expect { Slim::Template.new { source } }.to raise_error(Temple::InvalidExpression)
      expect { Slimi::Template.new { source } }.to raise_error(Slimi::Errors::CompileError)
    end
  end
end
