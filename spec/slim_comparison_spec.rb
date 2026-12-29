# frozen_string_literal: true

require_relative 'support/compare_slim'

RSpec.describe SlimComparison do
  SlimComparison::CASES.each do |example|
    it "matches Slim for #{example.fetch(:id)}" do
      [{}, { file: 'example.html.slim' }].each do |options|
        row = described_class.run(example, options)
        expect(row.fetch(:result)).to eq(example[:matching] ? :equal : :same_error), row.inspect
      end
    end
  end

  it 'keeps trailing whitespace and line endings' do
    expect(described_class.compare({ html: "x\n" }, { html: "x \n" })).to eq(:bytes)
    expect(described_class.compare({ html: "x\n" }, { html: "x\r\n" })).to eq(:bytes)
  end

  it 'renders with locals and explicit options' do
    example = { source: 'p.test= name', locals: { name: '<' } }
    row = described_class.run(example, attr_quote: "'")
    expect(row[:slim]).to eq(html: "<p class='test'>&lt;</p>")
    expect(row[:result]).to eq(:equal)
  end

  it 'compares template lines below attribute helpers' do
    row = described_class.run({ source: "/ note\np *{\"bad name\" => 1}" }, format: :xml)
    expect(row[:slimi]).to include(phase: :render, file: '(__TEMPLATE__)', line: 2)
    expect(row[:result]).to eq(:same_error)
  end

  it 'records errors raised during rendering' do
    row = described_class.run({ source: "- raise 'bad'" }, {})
    expect(row[:slimi]).to include(phase: :render, error: 'RuntimeError', line: 1)
    expect(row[:result]).not_to eq(:equal)
  end

  it 'uses the Tilt filename for parser errors' do
    row = described_class.run({ source: "p\n  a\n b" }, file: 'test.slim')
    expect(row[:slimi]).to include(phase: :prepare, file: '(__TEMPLATE__)', line: 3, column: 1)
  end

  it 'distinguishes failures and positions while ignoring wording' do
    error = { error: 'SyntaxError', line: 2, column: 3 }
    expect(described_class.compare(error, { html: '' })).to eq(:outcome)
    expect(described_class.compare(error, error.merge(line: 3))).to eq(:exception)
    expect(described_class.compare(error, error.merge(column: 4))).to eq(:exception)
    expect(described_class.compare(error, error.merge(error: 'OtherError', message: 'other'))).to eq(:same_error)
  end
end
