# frozen_string_literal: true

require 'open3'

RSpec.describe Slimi do
  it 'loads the compiler without loading its collaborators' do
    output, status = Open3.capture2e(RbConfig.ruby, '-Ilib', '-e', <<~RUBY)
      require 'slimi/compiler'
      abort unless Slimi.autoload?(:ControlCompiler)
      abort unless Slimi.autoload?(:Generator)
      abort unless Slimi.autoload?(:Translation)
      abort unless eval(Slimi.compile('p Hello')) == '<p>Hello</p>'
      abort if defined?(Tilt) || defined?(I18n)
    RUBY
    expect(status).to be_success, output
  end

  it 'loads the Rails template handler directly without Tilt' do
    output, status = Open3.capture2e(RbConfig.ruby, '-Ilib', '-e', <<~RUBY)
      require 'slimi/rails_template_handler'
      abort unless Slimi::RailsTemplateHandler.new.supports_streaming?
      abort if defined?(Tilt)
    RUBY
    expect(status).to be_success, output
  end

  it 'registers the slim handler with Action View when the Rails initializer runs' do
    output, status = Open3.capture2e(RbConfig.ruby, '-Ilib', '-e', <<~RUBY)
      require 'action_view'

      module Rails
        class Railtie
          def self.initializer(_name)
            yield
          end
        end
      end

      require 'slimi'
      ActionView::Base.empty
      handler = ActionView::Template.handler_for_extension(:slim)
      abort unless handler.is_a?(Slimi::RailsTemplateHandler)
    RUBY
    expect(status).to be_success, output
  end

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
