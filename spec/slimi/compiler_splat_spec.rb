# frozen_string_literal: true

require 'slim'
require 'slimi/compiler'

RSpec.describe Slimi::Compiler do
  describe '#call' do
    def render_slim(source, locals = {}, sort_attrs: true)
      Slim::Template.new(sort_attrs:) { source }.render(self, locals)
    end

    def render_compiler(source, context, sort_attrs: true)
      eval(described_class.new.call(source, sort_attrs:), context)
    end

    [
      'p *{a: 1, b: 2}',
      'div *{a: 1}',
      '#myid *hash This is my title',
      '.myclass *hash This is my title',
      '#myid.myclass *hash This is my title',
      '#myid.myclass *{class: [:secondclass, %w[x y z]]} *hash This is my title',
      'div *{a: 1, b: 2} *[[:c, 3], [:d, 4]] *[[:e, 5], [:f, 6]] This is my title',
      'h1 data-id="123" *hash This is my title',
      'a class=false *{class: true}',
      'p.a *{class: "b"}',
      'p *{class: "b"} class="a"',
      'p class="a" *{class: "b"} class="c"',
      'p *{class: "a"} *{class: "b"}',
      'p *[[:class, "a"], [:class, "b"]]',
      'p *{id: nil} id="a"',
      'p id=false *{id: "a"}',
      'p *{disabled: true}',
      'p *{disabled: false}',
      'p *{title: nil}',
      'p class=false *{class: true}',
      'p *{class: false} class=true',
      'p class="" *{class: "b"}',
      'p class=["a", nil, "", "b"] *{id: 1}',
      'p *{class: ["a", nil, "", "b"]}',
      'p *{id: "<x>"}',
      'p id=="<x>" *{a: 1}',
      'p class=="<b>" *{id: 1}',
      'p data={foo: 1} *{bar: 2}',
      'p *{data: {foo: 1}}',
      'p *{data: {foo: false, bar: nil, baz: true}}',
      'p *{aria: {hidden: true}}',
      'p *[[:b, 2], [:a, 1]] c="3"',
      'p *{"b" => 2, "a" => 1} c="3"',
      'p b="2" a="1" *{c: 3}',
      'p *{b: 2} a="1" *{c: 3}'
    ].each do |source|
      it "matches Slim for #{source.inspect}" do
        hash = { a: 'The letter a', b: 'The letter b' }
        expected = render_slim(source, { hash: })
        expect(render_compiler(source, binding)).to eq(expected)
      end
    end

    [
      true,
      false
    ].each do |sort_attrs|
      [
        'p *{b: 2, a: 1} c="3"',
        'p *[[:b, 2], [:a, 1]] c="3"',
        'p b="2" a="1" *{c: 3}',
        'p *{b: 2} a="1" *{c: 3}',
        'p data={foo: 1} *{bar: 2}'
      ].each do |source|
        it "matches Slim for #{source.inspect} when sort_attrs is #{sort_attrs}" do
          expected = render_slim(source, {}, sort_attrs:)
          expect(render_compiler(source, binding, sort_attrs:)).to eq(expected)
        end
      end
    end

    [
      'p id="a" *{id: "b"}',
      'p *{id: "b"} id="a"',
      '#myid *{id: "other"}',
      'p *[[:id, "a"], [:id, "b"]]',
      'p *{"id" => "from-string", :id => "from-symbol"}'
    ].each do |source|
      it "rejects duplicate ids for #{source.inspect} like Slim" do
        expect { render_slim(source) }.to raise_error(/Multiple id attributes specified/)
        expect { render_compiler(source, binding) }.to raise_error(Slimi::Errors::MultipleAttributesError, 'Multiple id attributes specified')
      end
    end

    it 'evaluates mixed attributes from left to right once' do
      source = 'p id=mark(:id, "i") *{class: mark(:splat_class, "c"), title: mark(:splat_title, "t")} data=mark(:data, "d")'
      calls = []
      context = Object.new
      context.define_singleton_method(:mark) do |name, value|
        calls << name
        value
      end
      expected = Slim::Template.new { source }.render(context)
      expect(calls).to eq(%i[id splat_class splat_title data])
      calls.clear
      expect(eval(described_class.new.call(source), context.instance_eval { binding })).to eq(expected)
      expect(calls).to eq(%i[id splat_class splat_title data])
    end

    it 'evaluates each splat expression once' do
      source = 'p *once_a *once_b'
      calls = []
      context = Object.new
      context.define_singleton_method(:once_a) do
        calls << :a
        { a: 1 }
      end
      context.define_singleton_method(:once_b) do
        calls << :b
        { b: 1 }
      end
      expected = Slim::Template.new { source }.render(context)
      expect(calls).to eq(%i[a b])
      calls.clear
      expect(eval(described_class.new.call(source), context.instance_eval { binding })).to eq(expected)
      expect(calls).to eq(%i[a b])
    end

    it 'stops evaluating attributes after a duplicate id' do
      source = 'p id=mark(:id, "a") *{id: mark(:splat_id, "b")} title=mark(:title, "t")'
      calls = []
      context = Object.new
      context.define_singleton_method(:mark) do |name, value|
        calls << name
        value
      end
      expect { Slim::Template.new { source }.render(context) }.to raise_error(/Multiple id attributes specified/)
      expect(calls).to eq(%i[id splat_id])
      calls.clear
      expect { eval(described_class.new.call(source), context.instance_eval { binding }) }.to raise_error(Slimi::Errors::MultipleAttributesError)
      expect(calls).to eq(%i[id splat_id])
    end

    it 'evaluates class values from left to right once' do
      source = 'p class=mark(:class1, "a") *{class: mark(:splat_class, "b")} class=mark(:class2, "c")'
      calls = []
      context = Object.new
      context.define_singleton_method(:mark) do |name, value|
        calls << name
        value
      end
      expected = Slim::Template.new { source }.render(context)
      expect(calls).to eq(%i[class1 splat_class class2])
      calls.clear
      expect(eval(described_class.new.call(source), context.instance_eval { binding })).to eq(expected)
      expect(calls).to eq(%i[class1 splat_class class2])
    end

    it 'keeps expanding a data hash when a splat is present' do
      source = 'p data={z: true, a: {label: name}, b: false, c: nil} *{id: 1}'
      name = 'n'
      expected = render_slim(source, { name: })
      expect(eval(described_class.new.call(source), binding)).to eq(expected)
    end

    it 'still rejects attribute interpolation when a splat is present' do
      source = 'p id="#{name}" *{a: 1}'
      expect { described_class.new.call(source) }.to raise_error(Slimi::UnsupportedFeatureError, /attribute interpolation/)
    end
  end
end
