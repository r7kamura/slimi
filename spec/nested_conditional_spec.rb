# frozen_string_literal: true

require 'slim'
require 'temple'
require_relative 'support/slim_examples'

RSpec.describe 'Slim' do
  slimi_template = Temple::Templates::Tilt(Slimi::Engine)
  slim_template = Temple::Templates::Tilt(Slim::Engine)
  markdown = File.read(File.expand_path('../docs/slim_nested_conditional.md', __dir__), encoding: 'UTF-8', universal_newline: true)
  examples = SlimExamples.new(markdown).read

  it 'reads the original example and the two nested-conditional examples' do
    expect(examples.size).to eq(3)
  end

  examples.each do |title, blocks|
    context title.sub('slim_specification.md', 'slim_nested_conditional.md') do
      let(:slim) do
        blocks.fetch('Slim')
      end

      let(:locals) do
        blocks.fetch('Local variables')
      end

      let(:expected_html) do
        blocks.fetch('HTML').delete_suffix("\n")
      end

      it 'renders the expected HTML' do
        html = slimi_template.new { slim }.render(Object.new, locals)
        expect(html.bytes).to eq(expected_html.bytes)
      end

      it 'matches Slim 5.2.2 byte for byte' do
        slimi_html = slimi_template.new { slim }.render(Object.new, locals)
        slim_html = slim_template.new { slim }.render(Object.new, locals)
        expect(slimi_html.bytes).to eq(slim_html.bytes)
        expect(slim_html.bytes).to eq(expected_html.bytes)
      end

      it 'keeps the selected child and the following sibling in place' do
        html = slimi_template.new { slim }.render(Object.new, locals)
        expect(html.bytes).to eq(expected_html.bytes)
        if slim.include?('signed_in')
          expect(html).to include('<a href="/account">Account</a><span>After</span>')
          expect(html).not_to include('Login')
          expect(html).to end_with('<footer>Next</footer>')
        elsif slim.include?('featured')
          expect(html).to include('<a href="/archive">Archive</a><p>After</p>')
          expect(html).not_to include('Featured')
        else
          expect(html).to eq('<h3 class="subtitle"><a href="#">Title true</a></h3>')
          expect(html).not_to include('Title false')
        end
      end
    end
  end

  describe 'the original example with a false condition' do
    let(:slim) do
      <<~SLIM
        h3.subtitle
          - if false
            a href="#" Title true
          - else
            a href="#" Title false
      SLIM
    end

    it 'renders the else link in Slim 5.2.2 and the current engine' do
      slimi_html = slimi_template.new { slim }.render
      slim_html = slim_template.new { slim }.render
      expected_html = '<h3 class="subtitle"><a href="#">Title false</a></h3>'
      expect(slimi_html.bytes).to eq(expected_html.bytes)
      expect(slim_html.bytes).to eq(expected_html.bytes)
    end
  end

  describe 'the signed-in example with the local flipped' do
    let(:slim) do
      examples.values.find { |blocks| blocks.fetch('Slim').include?('signed_in') }.fetch('Slim')
    end

    it 'renders the login link and keeps the following siblings' do
      locals = { signed_in: false }
      slimi_html = slimi_template.new { slim }.render(Object.new, locals)
      slim_html = slim_template.new { slim }.render(Object.new, locals)
      expected_html = '<nav class="menu" id="site"><a href="/login">Login</a><span>After</span></nav><footer>Next</footer>'
      expect(slimi_html.bytes).to eq(expected_html.bytes)
      expect(slim_html.bytes).to eq(expected_html.bytes)
    end
  end

  describe 'the featured example with the local flipped' do
    let(:slim) do
      examples.values.find { |blocks| blocks.fetch('Slim').include?('featured') }.fetch('Slim')
    end

    it 'renders the featured link and keeps the following sibling' do
      locals = { featured: true }
      slimi_html = slimi_template.new { slim }.render(Object.new, locals)
      slim_html = slim_template.new { slim }.render(Object.new, locals)
      expected_html = '<article class="card" data-id="42"><h2>Title</h2><a href="/featured">Featured</a><p>After</p></article>'
      expect(slimi_html.bytes).to eq(expected_html.bytes)
      expect(slim_html.bytes).to eq(expected_html.bytes)
    end
  end
end
