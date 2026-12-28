# frozen_string_literal: true

require 'slimi'
require 'slimi/translator'

abort unless Slimi.parse('p Hello').success?
abort unless eval(Slimi.compile("ruby:\n  name = '<'\np.a.b = name")) == '<p class="a b">&lt;</p>'
abort unless eval(Slimi::Engine.new(smart_text: true).call('p <&')) == '<p>&lt;&amp;</p>'
abort unless eval(Slimi::Engine.new.call('p <&')) == '<p><&</p>'
abort if defined?(Slim) || defined?(Temple) || defined?(Thor) || defined?(Tilt)

begin
  Slimi.compile("markdown:\n  Hello")
  abort
rescue Slimi::Errors::CompileError => e
  abort unless e.message.include?('tilt')
end
