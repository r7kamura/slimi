# frozen_string_literal: true

require 'slim'
require 'slimi'

RSpec.describe Slimi::Template do
  def render(template, source, options = {})
    template.new(options) { source }.render.b
  end

  def expect_matching_output(source, options = {})
    expect(render(Slimi::Template, source, options.dup)).to eq(render(Slim::Template, source, options.dup))
  end

  it 'keeps rendering settings local to a template' do
    expect_matching_output('p.a', pretty: true, sort_attrs: false)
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
    expect { described_class.new { "p a='x' a='y'" } }.to raise_error(Slimi::Errors::MultipleAttributesError, 'Multiple a attributes specified')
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
    it "renders #{source.inspect} with #{settings.inspect}" do
      expect_matching_output(source, settings)
    end
  end
end
