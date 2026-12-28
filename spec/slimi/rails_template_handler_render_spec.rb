# frozen_string_literal: true

require 'action_view'
require 'slim'

RSpec.describe Slimi::RailsTemplateHandler do
  let(:source) do
    "p title=safe = unsafe\nb= safe\ni== unsafe"
  end

  let(:locals) do
    { safe: '<em>&</em>'.html_safe, unsafe: '<&' }
  end

  let(:settings) do
    {}
  end

  let(:template) do
    ActionView::Template.new(source, 'show.slim', described_class.new(**settings), format: :html, locals: locals.keys)
  end

  let(:view) do
    ActionView::Base.with_empty_template_cache.empty
  end

  let(:html) do
    Slim::Template.new(use_html_safe: true) { source }.render(view, locals)
  end

  context 'with interpolated Markdown' do
    let(:source) do
      'markdown: #{unsafe} #{safe} #{{unsafe}}'
    end

    let(:locals) do
      { safe: '<em>B</em>'.html_safe, unsafe: '<b>A</b>' }
    end

    it 'appends converted HTML once and respects safe strings' do
      expect(template.render(view, locals)).to eq("<p>&lt;b&gt;A&lt;/b&gt; <em>B</em> <b>A</b></p>\n")
    end
  end

  [
    [['markdown:', '  #{unknown_name}', '  #{safe}'].join("\n"), NameError, 2],
    ['= unknown_name', NameError, 1],
    ["div\n  p = unknown_name", NameError, 2],
    ["p ok\np= raise('oops')", RuntimeError, 2],
    ["p= 1\n/ note\n\n- if true\n  p= [1,\n    raise('oops')]", RuntimeError, 6],
    ["p= 1\n- raise 'oops'", RuntimeError, 2],
    ["p= 1\np Hello \#{safe} \#{unknown_name}", NameError, 2],
    ["p= 1\np title=unknown_name", NameError, 2],
    ["p= 1\nruby:\n  value = 1\n  raise value.to_s", RuntimeError, 4],
    ["p= 1 # comment\np== unknown_name", NameError, 2]
  ].each do |input, exception, line|
    context "with #{input.inspect}" do
      let(:source) do
        input
      end

      def expect_template_error(exception, line, buffer = nil)
        expect { template.render(view, locals, buffer) }.to raise_error(ActionView::Template::Error) do |error|
          expect(error.cause).to be_a(exception)
          expect(error.line_number).to eq(line.to_s)
          expect(error.backtrace.first).to start_with("show.slim:#{line}:")
          expect(error.cause.backtrace_locations.first.lineno).to eq(line)
        end
      end

      it 'reports the failing template line' do
        expect_template_error(exception, line)
      end

      it 'reports the failing template line while streaming' do
        expect_template_error(exception, line, ActionView::StreamingBuffer.new(->(_) {}))
      end
    end
  end

  context 'with a heredoc in embedded Ruby' do
    let(:source) do
      "ruby:\n  value = <<~TEXT\n    foo\n  TEXT\np= value"
    end

    it 'preserves the newline after the terminator' do
      expect(template.render(view, locals)).to eq("<p>foo\n</p>")
    end
  end

  context 'with invalid Ruby' do
    let(:source) do
      "p ok\np= 1 +"
    end

    it 'reports a template syntax error' do
      expect { template.render(view, locals) }.to raise_error(ActionView::SyntaxErrorInTemplate) do |error|
        expect(error.backtrace.first).to start_with('show.slim:2:')
      end
    end
  end

  it 'renders safe strings, escaped expressions and raw expressions like Slim' do
    result = template.render(view, locals)
    expect(result).to be_html_safe
    expect(result).to eq(html)
  end

  context 'with tabs and spaces at the same indentation level' do
    let(:source) do
      "div\n\tp a\n \tp b"
    end

    it 'renders both siblings in buffered and streamed output' do
      chunks = []
      expect(template.render(view, locals).b).to eq(html.b)
      template.render(view, locals, ActionView::StreamingBuffer.new(->(chunk) { chunks << chunk }))
      expect(chunks.join.b).to eq(html.b)
    end
  end

  context 'with handler options' do
    let(:source) do
      'p@empty title=unsafe Test'
    end

    let(:settings) do
      { attr_quote: "'", shortcut: { '@' => { attr: 'role' } } }
    end

    it 'applies shortcuts and quoting to the streamed output' do
      expected = Slim::Engine.with_options(settings) { html }
      chunks = []
      template.render(view, locals, ActionView::StreamingBuffer.new(->(chunk) { chunks << chunk }))
      expect(chunks.join.b).to eq(expected.b)
    end
  end

  context 'with safe strings in attributes' do
    let(:source) do
      'p class=safe title="#{safe}#{unsafe}"'
    end

    it 'escapes only the unsafe interpolation' do
      expect(template.render(view, locals)).to eq(html)
    end
  end

  {
    "= if true\n  b Hi" => '<b>Hi</b>',
    "= if false\n  b Hi" => '',
    "= if false\n  b No\n- elsif true\n  i= unsafe\n- else\n  b No" => '<i>&lt;&amp;</i>',
    "== unless true\n  b No\n- else\n  i= safe" => '<i><em>&</em></i>',
    "div= if true\n  b= unsafe" => '<div><b>&lt;&amp;</b></div>'
  }.each do |conditional, expected|
    context "with #{conditional.inspect}" do
      let(:source) do
        "p Before\n#{conditional}\np After"
      end

      it 'renders the selected branch once' do
        expect(template.render(view, locals)).to eq("<p>Before</p>#{expected}<p>After</p>")
      end

      it 'streams the selected branch once' do
        chunks = []
        template.render(view, locals, ActionView::StreamingBuffer.new(->(chunk) { chunks << chunk }))
        expect(chunks.join).to eq("<p>Before</p>#{expected}<p>After</p>")
      end
    end
  end

  it 'streams the annotated template into the provided buffer' do
    allow(ActionView::Base).to receive(:annotate_rendered_view_with_filenames).and_return(true)
    chunks = []
    template.render(view, locals, ActionView::StreamingBuffer.new(->(chunk) { chunks << chunk }))
    expect(chunks.join).to eq("<!-- BEGIN show.slim -->\n#{html}<!-- END show.slim -->\n")
  end
end
