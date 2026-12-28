# frozen_string_literal: true

RSpec.describe Slimi do
  describe '.parse' do
    [
      ['p 前#{/}/.source}後', '/}/.source', 7, 17],
      ['p title="前#{%q!あ}い!}後" hi', '%q!あ}い!', 14, 25],
      ['p #{ "a#{ "}" }" }後', ' "a#{ "}" }" ', 4, 17],
      ['p 前#{{/}/.source}}後', '/}/.source', 8, 18]
    ].each do |source, expression, first, last|
      it "locates the expression in #{source}" do
        node = described_class.parse(source).document.each_descendant.find { |child| child.is_a?(Slimi::InterpolationNode) }
        location = node.content_location
        expect([location.slice, location.start_byte_offset, location.end_byte_offset]).to eq([expression, first, last])
      end
    end

    it 'keeps an unclosed interpolation as literal text' do
      source = '前#{/}/.source'
      expect(eval(described_class.compile("p #{source}"))).to eq("<p>#{source}</p>")
    end

    it 'renders an interpolation inside embedded JavaScript' do
      expect(eval(described_class.compile('javascript: alert(#{/}/.source})'))).to eq('<script>alert(})</script>')
    end

    it 'finds the end beyond a multibyte string' do
      text = 'あ' * 100
      expect(eval(described_class.compile("p \#{%q!#{text}}!}後"))).to eq("<p>#{text}}後</p>")
    end

    it 'reports the start of the line for an unclosed attribute' do
      error = described_class.parse('p title="前#{/}/.source" hi').errors.first
      expect([error.message, error.location.start_byte_offset]).to eq(['Unclosed attribute string', 0])
    end
  end
end
