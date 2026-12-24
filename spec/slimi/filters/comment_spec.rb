# frozen_string_literal: true

RSpec.describe Slimi::Filters::Comment do
  describe '#call' do
    subject do
      described_class.new.call(node)
    end

    context 'with :slimi :comment node' do
      let(:node) do
        [:multi, [:html, :tag, 'p', %i[html attrs], [:multi, [:newline], [:slimi, :comment, 5, 7, ' a'], [:newline]]]]
      end

      it 'removes it' do
        is_expected.to eq(
          [:multi, [:html, :tag, 'p', %i[html attrs], [:multi, [:newline], [:newline]]]]
        )
      end
    end
  end
end
