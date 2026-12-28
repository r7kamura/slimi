# frozen_string_literal: true

RSpec.describe Slimi::Engine do
  subject(:engine) do
    described_class.new(file: 'example.html.slim')
  end

  it 'reports a missing attribute delimiter' do
    expect { engine.call("div[\n  class=\"a\"\n") }.to raise_error(Slimi::Errors::AttributeClosingDelimiterNotFoundError)
  end

  it 'rejects an empty splat' do
    expect { engine.call("div(*)\n") }.to raise_error(Slimi::Errors::InvalidEmptyAttributeError)
  end

  it 'reports an unknown line indicator with its location' do
    expect { engine.call("div\n  $\n") }.to raise_error(Slimi::Errors::UnknownLineIndicatorError, /example.html.slim:2:3/)
  end

  it 'removes nested Slim comments' do
    expect(eval(engine.call("p\n  / a\n"))).to eq('<p></p>')
  end

  { '| #{a}' => [true, 4, 5], '| #{{a}}' => [false, 5, 6] }.each do |source, expected|
    it "preserves the escape flag and expression range for #{source}" do
      node = Slimi.parse(source).document.each_descendant(type: Slimi::InterpolationNode).first
      expect([node.escape?, node.content_location.start_byte_offset, node.content_location.end_byte_offset]).to eq(expected)
    end
  end

  it 'renders text without position metadata' do
    expect(eval(engine.call('| 1'))).to eq('1')
  end

  it 'renders nested text without position metadata' do
    expect(eval(engine.call('p a'))).to eq('<p>a</p>')
  end

  it 'passes the parsed document through the compiler and generator' do
    allow(Slimi).to receive(:parse).and_call_original
    allow(Slimi::Compiler).to receive(:new).and_call_original
    allow(Slimi::Generator).to receive(:new).and_call_original
    expect(eval(engine.call('p= "<"'))).to eq('<p>&lt;</p>')
    expect(Slimi).to have_received(:parse).once
    expect(Slimi::Compiler).to have_received(:new).once
    expect(Slimi::Generator).to have_received(:new).once
  end
end
