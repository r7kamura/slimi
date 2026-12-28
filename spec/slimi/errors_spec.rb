# frozen_string_literal: true

require 'open3'
require 'slimi'

RSpec.describe Slimi::Errors do
  ['slimi', 'slim slimi', 'slimi slim'].each do |libraries|
    it "preserves rescue clauses when loading #{libraries}" do
      output, status = Open3.capture2e(RbConfig.ruby, '-Ilib', '-e', <<~'RUBY', *libraries.split)
        ARGV.each do |library|
          require library
          Slimi::Engine.new.call('p ok') if library == 'slimi'
        end

        begin
          Slimi::Engine.new(file: 'view.slim').call("p\ndiv/ hi")
          abort 'Expected a syntax error'
        rescue Slim::Parser::SyntaxError => error
          abort unless error.is_a?(Slimi::Parser::SyntaxError)
          abort unless error.is_a?(Slimi::Errors::BaseError)
          abort unless [error.file, error.lineno] == ['view.slim', 2]
        end

        begin
          Slimi::Template.new { 'p *{"bad name" => 1}' }.render
          abort 'Expected an invalid attribute name'
        rescue Slim::InvalidAttributeNameError => error
          abort unless error.is_a?(Slimi::InvalidAttributeNameError)
          abort unless error.is_a?(Slimi::Errors::RenderError)
        end

        if ARGV.include?('slim')
          abort unless Slim::Template.new { 'p ok' }.render == '<p>ok</p>'
        end
      RUBY
      expect(status).to be_success, output
    end
  end
end
