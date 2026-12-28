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

  let(:template) do
    ActionView::Template.new(source, 'show.slim', described_class.new, format: :html, locals: locals.keys)
  end

  let(:view) do
    ActionView::Base.with_empty_template_cache.empty
  end

  let(:html) do
    Slim::Template.new(use_html_safe: true) { source }.render(view, locals)
  end

  it 'renders safe strings, escaped expressions and raw expressions like Slim' do
    result = template.render(view, locals)
    expect(result).to be_html_safe
    expect(result).to eq(html)
  end

  context 'with safe strings in attributes' do
    let(:source) do
      'p class=safe title="#{safe}#{unsafe}"'
    end

    it 'escapes only the unsafe interpolation' do
      expect(template.render(view, locals)).to eq(html)
    end
  end

  it 'streams the annotated template into the provided buffer' do
    allow(ActionView::Base).to receive(:annotate_rendered_view_with_filenames).and_return(true)
    chunks = []
    template.render(view, locals, ActionView::StreamingBuffer.new(->(chunk) { chunks << chunk }))
    expect(chunks.join).to eq("<!-- BEGIN show.slim -->\n#{html}<!-- END show.slim -->\n")
  end
end
