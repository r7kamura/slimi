# frozen_string_literal: true

require 'open3'
require 'tmpdir'

RSpec.describe Slimi, '.compile' do
  def render(source, **options)
    eval(described_class.compile(source, **options))
  end

  it 'compiles with only slimi required and keeps parsing lightweight' do
    program = <<~RUBY
      require 'slimi'
      abort unless Slimi.parse('p = 1').success?
      abort if defined?(Temple) || defined?(Tilt)
      abort unless Slimi.autoload?(:Compiler) && Slimi.autoload?(:Generator)
      print eval(Slimi.compile('p = 1 + 1'))
      abort if defined?(Slimi::Engine)
      abort unless Slimi.autoload?(:Template)
    RUBY
    output, errors, status = Open3.capture3(RbConfig.ruby, '-Ilib', '-e', program)
    expect(status).to be_success, errors
    expect(output).to eq('<p>2</p>')
  end

  it 'warns once for unknown options without changing the generated Ruby' do
    expected = described_class.compile('p Hello', pretty: true)
    expect do
      expect(described_class.compile('p Hello', pretty: true, prety: true, 'formt' => :html)).to eq(expected)
    end.to output("Slimi: ignoring unknown options: \"formt\", :prety\n").to_stderr
  end

  it 'accepts parser, extension and embedded engine options' do
    expect do
      described_class.compile('p Hello', default_tag: 'span', dictionary_access: [:key], include_dirs: [],
                                         markdown: {}, smart_text_escaping: false, tr_fn: '_', tr_mode: :dynamic)
    end.not_to output.to_stderr
  end

  it 'passes parser and output options to the compiler' do
    expect(render('.item', default_tag: 'span', attr_quote: "'")).to eq("<span class='item'></span>")
  end

  it 'preserves the compiler diagnostic for invalid indentation' do
    expect { described_class.compile("div\n    p a\n  p b") }.to raise_error(Slimi::TemplateError) do |error|
      expect(error.line_number).to eq(3)
      expect(error.column).to eq(2)
    end
  end

  ["div\n  $", "div\n  $\n"].each do |source|
    it "reports the preferred filename once for #{source.inspect}" do
      options = { file: 'root.slim', filename: 'view.slim' }
      result = described_class.parse(source, **options)
      expect(result).not_to be_success
      expect(result.document).to be_nil
      diagnostic = result.errors.first
      expect(diagnostic).to be_a(Slimi::Diagnostic)
      expect(diagnostic).to have_attributes(error_class: Slimi::Errors::UnknownLineIndicatorError, filename: 'view.slim')
      expect(diagnostic.location).to have_attributes(start_character_column: 2, start_line: 2)
      expect(diagnostic.message).to eq('view.slim: Unknown line indicator')
      expect { described_class.compile(source, **options) }.to raise_error(Slimi::TemplateError) do |error|
        expect([error.file, error.lineno, error.column]).to eq(['view.slim', 2, 2])
        expect(error.message).to eq("Unknown line indicator at view.slim:2:2\n  $\n  ^\n")
        expect(error).to be_a(Slimi::Errors::SlimSyntaxError)
        expect(error).to have_attributes(error: diagnostic.detail, line: source.lines.last, line_number: 2)
        expect(error.diagnostic).to have_attributes(error_class: diagnostic.error_class, filename: diagnostic.filename)
        expect(error.diagnostic.message).to eq(diagnostic.message)
        expect(error.cause).to be_nil
      end
    end
  end

  it 'keeps encoding diagnostics unprefixed and reports the file when compiling' do
    source = "\xFF"
    result = described_class.parse(source, file: 'view.slim')
    expect(result).not_to be_success
    expect(result.document).to be_nil
    expect(result.errors.first).to have_attributes(error_class: nil, filename: 'view.slim', message: 'invalid UTF-8 character')
    expect { described_class.compile(source, file: 'view.slim') }.to raise_error(Slimi::TemplateError) do |error|
      expect([error.file, error.error]).to eq(['view.slim', 'invalid UTF-8 character'])
    end
  end

  it 'keeps the placeholder for anonymous templates' do
    expect { described_class.compile('$') }.to raise_error(Slimi::TemplateError, "Unknown line indicator at (__TEMPLATE__):1:0\n$\n^\n")
  end

  it 'resolves includes relative to file and reports the parent template' do
    Dir.mktmpdir do |directory_path|
      file = File.join(directory_path, 'root.slim')
      File.write(File.join(directory_path, 'child.slim'), "div\n  $")
      expect { described_class.compile('include child', file:, include_dirs: ['.']) }.to raise_error(Slimi::TemplateError) do |error|
        expect(error.message.lines.first).to eq("Unknown line indicator at #{file}:2:2\n")
      end
      expect { described_class.compile('include child', filename: file, include_dirs: ['.']) }.to raise_error(Slimi::Errors::CompileError, 'Missing include child')
    end
  end

  it 'searches include directories only for the current call' do
    Dir.mktmpdir do |directory_path|
      File.write(File.join(directory_path, 'item.slim'), 'p Hello')
      expect(render('include item', include_dirs: [directory_path])).to eq('<p>Hello</p>')
      expect(render('include item')).to eq('<include>item</include>')
    end
  end

  it 'limits dictionary lookups to the current call' do
    source = 'p = 1 + 1'
    expect(render(source, logic_less: true, dictionary: '{ "1 + 1" => "sum" }')).to eq('<p>sum</p>')
    expect(render(source)).to eq('<p>2</p>')
  end

  it 'limits smart text escaping to the current call' do
    expect(render('p <&', smart_text: true)).to eq('<p>&lt;&amp;</p>')
    expect(render('p <&')).to eq('<p><&</p>')
  end

  it 'limits translation to the current call' do
    define_singleton_method(:translate) { |text| { 'Hello' => 'Hi' }.fetch(text) }
    expect(render('p Hello', tr: true, tr_fn: 'translate')).to eq('<p>Hi</p>')
    expect(render('p Hello')).to eq('<p>Hello</p>')
  end
end
