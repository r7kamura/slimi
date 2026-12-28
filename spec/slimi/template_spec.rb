# frozen_string_literal: true

require 'slim'
require 'slimi/tilt'

RSpec.describe Slimi::Template do
  it 'renders locals through the registered Tilt extension' do
    source = 'input(disabled value=name title="")'
    expected = Slim::Template.new(format: :html) { source }.render(nil, name: '<&')
    expect(Tilt['slimi'].new(format: :html) { source }.render(nil, name: '<&')).to eq(expected)
  end

  [{}, { outvar: '_slimi_attributes' }, { buffer: '_slimi_attributes' }].each do |options|
    it "renders splat attributes with #{options.inspect}" do
      template = described_class.new(options) { 'p *attrs' }
      expect(template.render(nil, attrs: { title: '<&' })).to eq('<p title="&lt;&amp;"></p>')
    end
  end

  it 'skips prefixes used by both the template and the output variable' do
    template = described_class.new(outvar: '_slimi1_attributes') { 'p *_slimi_attrs' }
    expect(template.render(nil, _slimi_attrs: { id: 'intro' })).to eq('<p id="intro"></p>')
  end

  it 'escapes dynamic attribute values with a custom output variable' do
    template = described_class.new(outvar: '_slimi_value') { 'p title=name' }
    expect(template.render(nil, name: '<&')).to eq('<p title="&lt;&amp;"></p>')
  end

  it 'keeps dynamic tag names separate from the output variable' do
    template = described_class.new(outvar: '_slimi_tag_1') { '*attrs Hello' }
    expect(template.render(nil, attrs: { tag: 'em' })).to eq('<em>Hello</em>')
  end

  %w[_slimi_capture_0 _slimi_result_0].each do |outvar|
    it "renders block output with #{outvar} as the output variable" do
      template = described_class.new(outvar:) { "== helper.call do\n  p Hello\np after" }
      expect(template.render(nil, helper: ->(&block) { block.call })).to eq('<p>Hello</p><p>after</p>')
    end
  end

  it 'restores the original output variable after rendering fails' do
    scope = Object.new
    scope.instance_variable_set(:@buffer, 'original')
    template = described_class.new(outvar: '@buffer') { 'p= raise "failed"' }
    expect { template.render(scope) }.to raise_error(RuntimeError, 'failed')
    expect(scope.instance_variable_get(:@buffer)).to eq('original')
  end

  it 'includes the filename in syntax errors' do
    expect { described_class.new('view.slim') { "div\n  $" } }.to raise_error(Slimi::Errors::UnknownLineIndicatorError, /view.slim:2:3/)
  end
end
