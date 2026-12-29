# frozen_string_literal: true

require 'open3'

RSpec.describe Slimi::Template do
  it 'registers the slim extension with Tilt' do
    expect(Tilt['test.slim']).to eq(described_class)
  end

  it 'resolves parent values inside dictionary sections' do
    source = <<~'SLIM'
      - people
        a href=url Hello #{name}
      -! missing
        p= title
    SLIM
    dictionary = { people: [{ 'name' => '<A>' }, { name: 'B' }], url: '/', title: 'End' }
    expect(described_class.new(logic_less: true) { source }.render(dictionary)).to eq(
      '<a href="/">Hello &lt;A&gt;</a><a href="/">Hello B</a><p>End</p>'
    )
  end

  it 'uses the supplied dictionary access order for lambda arguments' do
    dictionary = { 'list' => ->(&block) { block.call('a', 'b') } }
    template = described_class.new(logic_less: true, dictionary_access: :string) { "== list\n  p= self" }
    expect(template.render(dictionary)).to eq('<p>a</p><p>b</p>')
  end

  it 'rejects embedded Ruby in logic-less templates' do
    expect { described_class.new(logic_less: true) { 'ruby: puts 1' } }.to raise_error(Slimi::Errors::CompileError)
  end

  it 'preserves entities and joins smart text around tags' do
    source = "p\n  Hello &copy; &\n   again\n  b friend\n  !"
    expect(described_class.new(smart_text: true) { source }.render).to eq("<p>Hello &copy; &amp;\nagain\n<b>friend</b>!</p>")
  end

  it 'limits smart text to one template' do
    expect(described_class.new(smart_text: true) { 'p <&' }.render).to eq('<p>&lt;&amp;</p>')
    expect(described_class.new { 'p <&' }.render).to eq('<p><&</p>')
  end

  %i[dynamic static].each do |mode|
    it "reorders escaped values in #{mode} translation" do
      source = 'p title="text" Hi #{first} #{last}'
      settings = { tr: true, tr_fn: 'TestTranslations.translate', tr_mode: mode }
      translator = Class.new do
        def self.translate(text)
          text == 'Hi %1 %2' ? '%2, %1' : text
        end
      end
      stub_const('TestTranslations', translator)
      template = described_class.new(settings) { source }
      expect(template.render(Object.new, first: '<A>', last: 'B')).to eq('<p title="text">B, &lt;A&gt;</p>')
    end
  end

  it 'loads I18n and falls back to the original text' do
    program = <<~'RUBY'
      require 'i18n'
      require 'slimi/translator'
      I18n.backend.store_translations(:en, 'Hello' => 'Hi')
      abort unless Slimi::Template.new { "p Hello" }.render == "<p>Hello</p>"
      print Slimi::Template.new(tr: true, tr_fn: '::Slimi::Translator.i18n_text') { "p Hello\np Missing" }.render
    RUBY
    output, errors, status = Open3.capture3(RbConfig.ruby, '-Ilib', '-e', program)
    expect(status).to be_success, errors
    expect(output).to eq('<p>Hi</p><p>Missing</p>')
  end

  it 'reports a missing partial only when includes are enabled' do
    expect(described_class.new { 'include missing' }.render).to eq('<include>missing</include>')
    expect { described_class.new(include_dirs: []) { 'include missing' } }.to raise_error(Slimi::Errors::CompileError)
  end
end
