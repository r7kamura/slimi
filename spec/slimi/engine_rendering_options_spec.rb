# frozen_string_literal: true

require 'slim'
require 'slimi'

RSpec.describe Slimi::Engine do
  def render(template, source, options = {})
    template.new(options) { source }.render.b
  end

  def expect_matching_output(source, options = {})
    expect(render(Slimi::Template, source, options.dup)).to eq(render(Slim::Template, source, options.dup))
  end

  it 'applies global settings before scoped and individual overrides' do
    source = "div\n  p.title z=1 a=2 Hi"
    engines = [Slim::Engine, described_class]
    engines.each { |engine| engine.set_options(pretty: true, sort_attrs: false) }
    expect_matching_output(source)
    Slim::Engine.with_options(attr_quote: "'", pretty: false) do
      described_class.with_options(attr_quote: "'", pretty: false) do
        expect_matching_output(source)
        expect_matching_output(source, attr_quote: '"', pretty: true, sort_attrs: true)
        expect(Thread.new { render(Slimi::Template, source) }.value).to eq(Thread.new { render(Slim::Template, source) }.value)
      end
    end
    expect_matching_output(source)
  ensure
    engines.each { |engine| engine.set_options(pretty: false, sort_attrs: true) }
  end

  it 'restores nested settings after exceptions' do
    described_class.with_options(attr_quote: "'") do
      expect { described_class.with_options(attr_quote: '"') { raise 'stop' } }.to raise_error('stop')
      expect(render(Slimi::Template, 'p.a')).to eq("<p class='a'></p>")
    end
    expect_matching_output('p.a')
  end

  it 'reads shortcut definitions from parser settings' do
    parsers = [Slim::Parser, Slimi::Parser]
    parsers.each { |parser| parser.options[:shortcut]['~'] = { attr: ->(name) { { class: "styled-#{name}" } } } }
    expect_matching_output('~one~two')
  ensure
    parsers.each { |parser| parser.options[:shortcut].delete('~') }
  end

  it 'rejects duplicate unmergeable attributes during preparation' do
    expect { Slimi::Template.new { "p a='x' a='y'" } }.to raise_error(Temple::FilterError, 'Multiple a attributes specified')
  end

  [
    ["custom\nbr", { autoclose: %w[custom] }],
    ["div\n  p text", { pre_tags: %w[div], pretty: true }],
    ["javascript:\n  alert(1)", { format: :html, js_wrapper: :guess }],
    ["|\n\tone\n \ttwo", { tabsize: 1 }],
    ["p a='x' a='y'", { merge_attrs: { 'a' => ',' } }],
    ["p a=['x', nil, 'y'] a='z'", { merge_attrs: { 'a' => ',' } }],
    ["p.a.b class=['c', 'd']", { merge_attrs: { 'class' => '-' } }],
    ["p.a *{class: ['', '<', '']}", { merge_attrs: { 'class' => '-' } }],
    ["p z=1 a=2 class=['', '<', ''] = '<b>'", { attr_quote: "'", sort_attrs: false }],
    ["p z=1 *{a: '<', class: ['', '&', '']} = '<b>'", { attr_quote: "'", sort_attrs: false }]
  ].each do |source, settings|
    it "renders #{source.inspect} with scoped #{settings.inspect}" do
      Slim::Engine.with_options(settings) do
        described_class.with_options(settings) { expect_matching_output(source) }
      end
    end
  end
end
