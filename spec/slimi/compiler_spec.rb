# frozen_string_literal: true

require 'slim'
require 'slimi/compiler'

RSpec.describe Slimi::Compiler do
  describe '#call' do
    [
      '',
      'p',
      '*{a: 1, b: 2}',
      '*{tag: :strong, class: :a} class="b#{name}" title=="&#{name}"=<> name',
      'p.a class=="&#{name}" class=name title="#{{name}}"',
      'p.a class==name aria={hidden: false} title="A&#{name}"',
      'p data=={label: name} title==name',
      'p title="A&#{name}#{{name}}" *{id: 1}',
      'a<> href=name =<> name',
      "|<> first\n    second",
      "|\r\n  first\r\n    second",
      '| <b> #{name} #{{name}}',
      "| first\n    \#{name}\n  last",
      'p title==name',
      'p title="#{name}"',
      'p>',
      '=< name',
      '==<> name',
      'p=>> name',
      'p #{{name}}',
      "p hi\n  there",
      'br',
      '#main.note Hi',
      '.first.second',
      'p title="Hi" id="greeting" Hello',
      'a href=name title="Read" Go',
      %q(p title="<A & B>'" data-text='"'),
      'input value=name',
      'p title=nil',
      'p title=false',
      'p data={foo:1}',
      'p data={z:true,a:{label:name},b:false,c:nil} data-id="1"',
      'p data=name',
      'input disabled=true',
      "p\n  | Read\n  a<> href=name here\n  | today",
      'custom-element/',
      "section\n  h1 Title\n  p Hello\nfooter",
      'p: strong Hello',
      '| <b>literal</b>',
      "| first\n| second",
      "' first\n| second",
      'p Hello #{name}!',
      'p #{name} #{name.size}',
      'p \#{name}',
      '| #{ { key: name }.fetch(:key) }',
      '= name',
      'p= name',
      "p= name\np== name",
      '== name',
      "- if true\n  p yes\n/ comment\n- else\n  p no",
      "- if false\n  p yes\n/ comment\n- else\n  p no",
      '= nil',
      '= false',
      '= 1 + 2',
      "- if true\n  p yes\n- else\n  p no",
      "- if false\n  p no\n- else\n  p yes",
      "- if false\n  p no\n- elsif true\n  p= name\n- else\n  p no",
      "- unless false\n  p yes\n- else\n  p no",
      "- if false\n  = raise\np after",
      "div\n  - if true\n    - if false\n      p no\n    - else\n      p yes\n  p after"
    ].each do |source|
      it "matches Slim with Engine and Compiler for #{source.inspect}" do
        name = %q(<A & B>"')
        expected = Slim::Template.new { source }.render(self, name:)
        expect(eval(Slimi::Engine.new.call(source), binding)).to eq(expected)
        expect(eval(described_class.new.call(source), binding)).to eq(expected)
      end
    end

    [
      '.alpha class="beta" class=nil class="gamma"',
      '.alpha class="beta" class="" class="gamma"',
      '.alpha class="beta" class=[[""], :gamma, nil, :delta, [true, false]]',
      '.alpha class=:beta,:gamma',
      'p class=:a,:b',
      'p class=[:a]',
      'p class=[nil,["",nil]] class=""',
      'a class=true class=false',
      'a class=false',
      'a class=true',
      'p.a class="<b>" class=[name,["&"]]'
    ].each do |source|
      it "matches Slim for #{source.inspect}" do
        name = %q(<A & B>"')
        expected = Slim::Template.new { source }.render(self, name:)
        expect(eval(described_class.new.call(source), binding)).to eq(expected)
      end
    end

    it 'evaluates each attribute once and escapes literal classes and dynamic values' do
      values = [false, '<&', 'unused']
      source = 'p class="A&B" hidden=values.shift title=values.shift Hello'
      expect(eval(described_class.new.call(source), binding)).to eq('<p class="A&amp;B" title="&lt;&amp;">Hello</p>')
      expect(values).to eq(['unused'])
    end

    it 'evaluates each class expression once and captures its value before the next expression' do
      source = 'p.a class=record.call(:b) class=record.call(:c)'
      calls = []
      record = ->(value) { calls << value }
      expected = Slim::Template.new { source }.render(self, record:)
      expect(calls).to eq(%i[b c])
      calls.clear
      expect(eval(described_class.new.call(source), binding)).to eq(expected)
      expect(calls).to eq(%i[b c])
    end

    it 'preserves data key order when sorting is disabled' do
      source = 'p data={z:1,a:2}'
      expected = Slim::Template.new(sort_attrs: false) { source }.render
      expect(eval(described_class.new.call(source, sort_attrs: false))).to eq(expected)
    end

    it 'rejects invalid data attribute names' do
      source = 'p data={"bad key"=>1}'
      expect { eval(described_class.new.call(source)) }.to raise_error(Slimi::Errors::InvalidAttributeNameError)
    end

    it 'rejects duplicate data attributes after expansion' do
      source = 'p data={foo:1} data-foo="2"'
      expect { eval(described_class.new.call(source)) }.to raise_error(Slimi::Errors::MultipleAttributesError)
    end

    it 'sorts attributes by default and preserves source order when requested' do
      compiler = described_class.new
      source = 'p title="Hi" id="greeting" Hello'
      expect(eval(compiler.call(source, sort_attrs: false))).to eq('<p title="Hi" id="greeting">Hello</p>')
      expect(eval(compiler.call(source))).to eq('<p id="greeting" title="Hi">Hello</p>')
    end

    {
      "- else\n  p orphan" => 'control statement'
    }.each do |source, feature|
      it "rejects #{source.inspect} during compilation" do
        expect { described_class.new.call(source) }.to raise_error(Slimi::UnsupportedFeatureError, /#{feature} at line 1/)
      end
    end

    it 'reports the first parser error' do
      source = 'p #{'
      expect { described_class.new.call(source) }.to raise_error(Slimi::TemplateError) do |error|
        expect(error.diagnostic.message).to eq(Slimi.parse(source).errors.first.message)
        expect(error.line_number).to eq(1)
      end
    end
  end
end
