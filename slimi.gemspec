# frozen_string_literal: true

require_relative 'lib/slimi/version'

Gem::Specification.new do |spec|
  spec.name          = 'slimi'
  spec.version       = Slimi::VERSION
  spec.authors       = ['Ryo Nakamura']
  spec.email         = ['r7kamura@gmail.com']

  spec.summary       = 'Yet another implementation for Slim template language.'
  spec.homepage      = 'https://github.com/r7kamura/slimi'
  spec.license       = 'MIT'
  spec.required_ruby_version = '>= 3.3'

  spec.metadata['homepage_uri'] = spec.homepage
  spec.metadata['source_code_uri'] = spec.homepage
  spec.metadata['changelog_uri'] = "#{spec.homepage}/releases"
  spec.metadata['rubygems_mfa_required'] = 'true'

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    %w[LICENSE.txt README.md VERSION] + Dir['lib/**/*.rb']
  end
  spec.require_paths = ['lib']
end
