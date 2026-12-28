# frozen_string_literal: true

require 'slimi'
require 'slimi/translator'

abort unless Slimi.parse('p Hello').success?
abort unless Slimi.parse('p #{user.name}').success?
abort if defined?(Prism)
abort unless eval(Slimi.compile('p #{/}/.source}')) == '<p>}</p>'
abort unless eval(Slimi.compile("ruby:\n  name = '<'\np.a.b = name")) == '<p class="a b">&lt;</p>'
abort unless eval(Slimi.compile('p <&', smart_text: true)) == '<p>&lt;&amp;</p>'
abort unless eval(Slimi.compile('p <&')) == '<p><&</p>'
abort if defined?(Slim) || defined?(Temple) || defined?(Thor) || defined?(Tilt)

begin
  Slimi.compile("markdown:\n  Hello")
  abort
rescue Slimi::Errors::CompileError => e
  abort unless e.message.include?('tilt')
end
