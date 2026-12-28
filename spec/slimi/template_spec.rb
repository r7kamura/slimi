# frozen_string_literal: true

require 'slim'
require 'slimi/tilt'

RSpec.describe Slimi::Template do
  it 'accepts Tilt options passed through by older versions' do
    expect do
      described_class.new(compiled_path: nil, default_fixed_locals: nil, extract_fixed_locals: false, fixed_locals: nil) { 'p Hello' }
    end.not_to output.to_stderr
  end

  it 'warns only once for a misspelled option across preparation and rendering' do
    allow(Slimi::Parser).to receive(:options).and_return({ prety: false })
    expect do
      template = described_class.new(default_encoding: 'UTF-8', mime_type: 'text/html', outvar: '_buf', prety: true, scope_class: Object) { 'p Hello' }
      2.times { expect(template.render).to eq('<p>Hello</p>') }
    end.to output("Slimi: ignoring unknown options: :prety\n").to_stderr
  end

  it 'prefers filename over the Tilt file for syntax errors' do
    expect { described_class.new('view.slim', filename: 'custom.slim') { "div\n  $\n" } }.to raise_error(Slimi::Parser::SyntaxError) do |error|
      expect([error.file, error.lineno, error.column]).to eq(['custom.slim', 2, 2])
      expect(error.message).to eq("Unknown line indicator at custom.slim:2:2\n  $\n  ^\n")
      expect(error.cause).to be_a(Slimi::TemplateError)
      expect(error.cause.message).to eq(error.message)
      expect(error.backtrace.drop(1)).to eq(error.cause.backtrace)
      expect(error.backtrace.first).to eq('custom.slim:2')
    end
  end

  it 'keeps the line blank for an unclosed attribute string' do
    expect { described_class.new('view.slim') { 'p title="x' } }.to raise_error(Slimi::Parser::SyntaxError) do |error|
      expect(error.line).to eq('')
      expect(error.message.lines.first).to eq("Unclosed attribute string at view.slim:1:0\n")
    end
  end

  it 'replaces nested parser settings only for the current template' do
    defaults = { shortcut: { '.' => { attr: 'id', additional_attrs: { title: 'default' } } } }
    allow(Slimi::Parser).to receive(:options).and_return(defaults)
    custom = described_class.new(shortcut: { '.' => { attr: 'title' } }) { '.x' }
    expect(custom.render).to eq('<div title="x"></div>')
    expect(described_class.new { '.x' }.render).to eq('<div id="x" title="default"></div>')
    expect(eval(Slimi.compile('.x'))).to eq('<div class="x"></div>')
  end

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

  [
    "ruby: a = 1\n= missing_name",
    "\nruby:\n  a = 1\n  b = 2\n= a + b\n= missing_name",
    "ruby:\n  a = 1\n\n= missing_name"
  ].each do |source|
    it "reports the same line after embedded Ruby for #{source.inspect}" do
      expect { Slim::Template.new('view.slim') { source }.render }.to raise_error(NameError) do |error|
        position = error.backtrace.first.split(':').take(2)
        expect { described_class.new('view.slim') { source }.render }.to raise_error(NameError) do |actual|
          expect(actual.backtrace.first.split(':').take(2)).to eq(position)
        end
      end
    end
  end

  [
    "= foo,\n  bar,\n",
    "\n.#test\n",
    "\ndiv.#test\n",
    "p\n  img src=[hash[1] + hash[2]\n",
    "p title=\"\#{name\"\n",
    "section\n  p title=\"??\" id=\n",
    'html: body: /comment',
    'img / text',
    '*'
  ].each do |source|
    it "matches the parser position for #{source.inspect}" do
      expect { Slim::Template.new('view.slim') { source } }.to raise_error(Slim::Parser::SyntaxError) do |reference|
        expect { described_class.new('view.slim') { source } }.to raise_error(Slimi::Parser::SyntaxError) do |error|
          expect(error).to have_attributes(file: reference.file, lineno: reference.lineno, column: reference.column, line: reference.line)
          expect(error.backtrace.first).to eq(reference.backtrace.first)
        end
      end
    end
  end

  it 'includes the filename in syntax errors' do
    expect { described_class.new('view.slim') { "div\n  $" } }.to raise_error(Slimi::Parser::SyntaxError, /view.slim:2:2/)
  end
end
