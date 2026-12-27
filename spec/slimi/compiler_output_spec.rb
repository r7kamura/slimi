# frozen_string_literal: true

require 'slim'
require 'slimi/compiler'

RSpec.describe Slimi::Compiler do
  describe '#call' do
    [
      "section\n  = greeting\n  | !\n",
      "section\n  => greeting\n  | !\n",
      "aside= greeting\n| !\n",
      "aside=> greeting\n| !\n",
      "section\n  == snippet\n  | !\n",
      "section\n  ==> snippet\n  | !\n",
      "aside== snippet\n| !\n",
      "aside==> snippet\n| !\n"
    ].each do |source|
      it "matches Slim byte for byte for #{source.inspect}" do
        greeting = 'Hi & bye'
        snippet = '<i>Hi</i>'
        expected = Slim::Template.new { source }.render(self, greeting:, snippet:)
        expect(eval(described_class.new.call(source), binding).bytes).to eq(expected.bytes)
      end
    end

    ['=', '=>', '==', '==>'].each do |operator|
      it "evaluates each #{operator} expression once" do
        source = "section\n  #{operator} record.call(:nested)\naside#{operator} record.call(:inline)\n"
        calls = []
        record = lambda do |position|
          calls << position
          '<b>&</b>'
        end
        expected = Slim::Template.new { source }.render(self, record:)
        expect(calls).to eq(%i[nested inline])
        calls.clear
        expect(eval(described_class.new.call(source), binding).bytes).to eq(expected.bytes)
        expect(calls).to eq(%i[nested inline])
      end
    end
  end
end
