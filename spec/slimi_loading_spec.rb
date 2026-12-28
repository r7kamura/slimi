# frozen_string_literal: true

require 'open3'

RSpec.describe Slimi do
  it 'loads Slimi without a Railtie when only Rails is defined' do
    output, status = Open3.capture2e(RbConfig.ruby, '-Ilib', '-e', <<~RUBY)
      module Rails
      end

      require 'slimi'
      abort if defined?(Slimi::Railtie)
    RUBY
    expect(status).to be_success, output
  end
end
