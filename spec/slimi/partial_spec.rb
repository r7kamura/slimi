# frozen_string_literal: true

require 'action_view'
require 'tmpdir'

RSpec.describe Slimi::Partial do
  let(:scope) do
    Object.new.tap do |object|
      def object.capture
        yield
      end
    end
  end

  it 'preserves the parent capture when both blocks start at byte zero' do
    Dir.mktmpdir do |directory|
      File.write(File.join(directory, 'item.slim'), "== capture do\n  b Hi")
      template = Slimi::Template.new(include_dirs: [directory]) { "== capture do\n  p A\n  include item\n  p B" }
      expect(template.render(scope)).to eq('<p>A</p><b>Hi</b><p>B</p>')
    end
  end

  it 'avoids buffer names used only in included files' do
    Dir.mktmpdir do |directory|
      File.write(File.join(directory, 'local.slim'), '- _slimi_buffer = "x"')
      template = Slimi::Template.new(include_dirs: [directory]) { "p A\ninclude local\np B" }
      expect(template.render).to eq('<p>A</p><p>B</p>')
    end
  end

  it 'checks all directories for an exact match before adding the Slim extension' do
    Dir.mktmpdir do |directory|
      Dir.mkdir(File.join(directory, 'first'))
      Dir.mkdir(File.join(directory, 'second'))
      File.write(File.join(directory, 'first/item.slim'), 'b First')
      File.write(File.join(directory, 'second/item'), 'Second')
      template = Slimi::Template.new(File.join(directory, 'show.slim'), include_dirs: %w[first second]) { 'include item' }
      expect(template.render).to eq('Second')
    end
  end

  it 'preserves locals from nested includes across Rails output blocks' do
    Dir.mktmpdir do |directory|
      File.write(File.join(directory, 'header.slim'), 'include local')
      File.write(File.join(directory, 'local.slim'), "- _slimi_result_0 = 'A'\n- _slimi1_result_0 = 'B'")
      File.write(File.join(directory, 'footer.slim'), 'include values')
      File.write(File.join(directory, 'values.slim'), "= _slimi_result_0\n= _slimi1_result_0")
      source = "include header\n== capture do\n  b Hi\ninclude footer"
      handler = Slimi::RailsTemplateHandler.new(include_dirs: [directory])
      template = ActionView::Template.new(source, 'show.slim', handler, format: :html, locals: [])
      expect(template.render(ActionView::Base.with_empty_template_cache.empty, {})).to eq('<b>Hi</b>AB')
    end
  end

  it 'renders nested, sibling and repeated includes in order with Tilt and Rails' do
    Dir.mktmpdir do |directory|
      File.write(File.join(directory, 'item.slim'), "== capture do\n  i= number\n  include label")
      File.write(File.join(directory, 'label.slim'), "== capture do\n  b Hi")
      source = <<~SLIM
        == capture do
          p A
          - 2.times do |number|
            include item
          include label
          p B
      SLIM
      expected = '<p>A</p><i>0</i><b>Hi</b><i>1</i><b>Hi</b><b>Hi</b><p>B</p>'
      view = ActionView::Base.with_empty_template_cache.empty
      handler = Slimi::RailsTemplateHandler.new(include_dirs: [directory])
      template = ActionView::Template.new(source, 'show.slim', handler, format: :html, locals: [])
      expect(template.render(view, {})).to eq(expected)
      chunks = []
      template.render(view, {}, ActionView::StreamingBuffer.new(->(chunk) { chunks << chunk }))
      expect(chunks.join).to eq(expected)
      expect(Slimi::Template.new(include_dirs: [directory]) { source }.render(scope)).to eq(expected)
    end
  end
end
