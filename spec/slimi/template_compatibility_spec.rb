# frozen_string_literal: true

require 'slim'
require 'slimi'

RSpec.describe Slimi::Template do
  [
    ['div(*)', NoMethodError],
    ['p *nil', NoMethodError],
    ['#alpha *{id: "beta"}', RuntimeError],
    ['p *{"bad name" => 1}', Slimi::InvalidAttributeNameError]
  ].each do |source, exception|
    it "reports the template line below the attribute helper for #{source}" do
      template = described_class.new('view.slim', 10) { "/ note\n#{source}" }
      expect { template.render }.to raise_error(exception) do |error|
        expect(error.backtrace.first).to include('attribute_renderer.rb')
        expect(error.backtrace.find { |frame| frame.start_with?('view.slim:') }).to start_with('view.slim:11:')
      end
    end
  end

  it 'reports the template line of a failing expression with an initial line offset' do
    template = described_class.new('view.slim', 10) { "/ note\np Hi\np = missing_value" }
    expect { template.render }.to raise_error(NameError) do |error|
      expect(error.backtrace.first).to start_with('view.slim:12:')
    end
  end

  [
    ['p = 1 +', 1],
    ["p \u732b\np = 1 +", 2],
    ['p title=(1 +)', 1],
    ["p \u732b\np = (", 2]
  ].each do |source, line|
    it "reports the offending expression in #{source.inspect}" do
      template = described_class.new('view.slim', 10) { source }
      expect { template.render }.to raise_error(SyntaxError) do |error|
        expect(error.message).to start_with("view.slim:#{line + 9}:")
      end
    end
  end

  [
    ["div\n\tp a\n \tp b"],
    ["div\n \tp a\n\tp b"],
    ["div\n\tp a\n  p b", { tabsize: 2 }],
    ["div\n\t\tp a\n \t \tp b", { tabsize: 8 }],
    ["div\n \t| a\n\t  b"],
    ['p#'],
    ['p.foo.'],
    ["div\n  p.foo#\n"],
    ['p.'],
    ['#'],
    ['.']
  ].each do |source, options = {}|
    it "matches Slim byte for byte for #{source.inspect} with #{options.inspect}" do
      expected = Slim::Template.new(options) { source }.render
      expect(described_class.new(options) { source }.render.b).to eq(expected.b)
    end
  end

  it 'reports the failing line inside embedded Ruby' do
    template = described_class.new('view.slim') { "ruby:\n  value = 1\n  raise value.to_s" }
    expect { template.render }.to raise_error(RuntimeError, '1') do |error|
      expect(error.backtrace.first).to start_with('view.slim:3:')
    end
  end

  [
    ["- n = 1 if true\n- n = 2 unless true\np = n"],
    ["- n = 0\n- n += 1\np = n"],
    ["- @n = 1\n- @n += 2\np = @n"],
    ["- a = b = []\n- a << 1 if true\np = b.first"],
    ["- item = Struct.new(:value).new\n- item.value = 1\np = item.value"],
    ["- raise 'oops' unless true\np ok"],
    ["- case 2 when 1\n  p no\n- when 2\n  p yes\n- else\n  p no"],
    ["- case 'when'\n- when 'when'\n  p yes"],
    ["css []:\n  p {}"],
    ["javascript ():\n  alert(1)"],
    ["<main>\n  p = 1\n</main>"],
    ["/! first\n\n  second"],
    ['a title="{"key"}"'],
    ["a title=\"one\n  two\""],
    ["a title=\"one\\\n  two\""],
    ["a href=1+\\\n  1 Link"],
    ['**{tag: :span, id: 1}', { splat_prefix: '**' }],
    ['p *${title: 1}', { splat_prefix: '*$' }],
    ['p data={a_b: {c_d: 1}} aria={a_b: 2}', { hyphen_underscore_attrs: true }],
    ['p data={a_b: 1}'],
    ['*{data: {a_b: 1}}', { hyphen_underscore_attrs: true }],
    ['^items', { shortcut: { '^' => { tag: 'script', attr: 'data-binding', additional_attrs: { type: 'application/json' } } } }],
    ['~foo~bar', { shortcut: { '~' => { attr: ->(value) { { class: "styled-#{value}" } } } } }],
    ['#one id="two"', { merge_attrs: { 'id' => '-' } }],
    ['p title=("<") class=("&") = "<b>"', { disable_escape: true }],
    ["/[if IE]\n  p yes", { pretty: true }],
    ["document\n  child text", { format: :xml, pretty: true }],
    ['*{tag: :span} Link', { pretty: true }],
    ["|\n\tone\n \ttwo", { tabsize: 4 }],
    ["|\n\tone\n \t\ttwo", { tabsize: 1 }]
  ].each do |source, options = {}|
    it "matches Slim for #{source.inspect} with #{options.inspect}" do
      expect(described_class.new(options) { source }.render(Object.new)).to eq(Slim::Template.new(options) { source }.render(Object.new))
    end
  end
end
