# frozen_string_literal: true

require 'open3'
require 'slimi'

RSpec.describe Slimi::Errors do
  it 'does not expose obsolete syntax errors' do
    expect(described_class.constants(false)).not_to include(
      :LineEndingNotFoundError,
      :UnexpectedIndentationError,
      :UnexpectedTextAfterClosedTagError
    )
  end

  it 'supports constructing and subclassing the error classes' do
    expect(described_class::BaseError.superclass).to eq(StandardError)
    expect(described_class::RenderError.superclass).to eq(described_class::BaseError)
    expect(described_class::SlimSyntaxError.superclass).to eq(described_class::BaseError)
    expect(described_class::MultipleAttributesError.superclass).to eq(described_class::RenderError)
    expect(Slimi::InvalidAttributeNameError.superclass).to eq(described_class::RenderError)
    [described_class::BaseError, described_class::RenderError].each do |type|
      expect(type.new('message').message).to eq('message')
      expect { raise Class.new(type), 'message' }.to raise_error(type)
    end
  end

  ['slimi', 'slim slimi', 'slimi slim'].each do |libraries|
    it "isolates exception classes when loading #{libraries}" do
      output, status = Open3.capture2e(RbConfig.ruby, '-Ilib', '-e', <<~'RUBY', *libraries.split)
        def slim_constants
          [Slim, Slim::Parser].map do |namespace|
            namespace.constants(false).to_h { |name| [name, namespace.const_get(name, false)] }
          end
        end

        original = nil
        ARGV.each do |library|
          require library
          if library == 'slim'
            original = slim_constants
          else
            abort unless Slimi.parse('p ok').success?
            abort unless Slimi::Template.new { 'p ok' }.render == '<p>ok</p>'
            abort if !original && defined?(::Slim)
          end
        end

        begin
          Slimi::Template.new('view.slim') { "p\ndiv/ hi" }
          abort 'Expected a syntax error'
        rescue Slimi::Errors::SlimSyntaxError => error
          abort unless error.is_a?(Slimi::Parser::SyntaxError)
          abort unless [error.file, error.lineno] == ['view.slim', 2]
        end

        begin
          Slimi::Template.new { 'p *{"bad name" => 1}' }.render
          abort 'Expected an invalid attribute name'
        rescue Slimi::Errors::RenderError => error
          abort unless error.is_a?(Slimi::InvalidAttributeNameError)
        end

        if original
          abort unless original == slim_constants
          abort unless Slim::Template.new { 'p ok' }.render == '<p>ok</p>'
        else
          abort if defined?(::Slim)
        end
      RUBY
      expect(status).to be_success, output
    end
  end
end
