# frozen_string_literal: true

require 'slim'
require 'slimi/tilt'

RSpec.describe Slimi::Template do
  it 'renders locals through the registered Tilt extension' do
    source = 'input(disabled value=name title="")'
    expected = Slim::Template.new(format: :html) { source }.render(nil, name: '<&')
    expect(Tilt['slimi'].new(format: :html) { source }.render(nil, name: '<&')).to eq(expected)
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
