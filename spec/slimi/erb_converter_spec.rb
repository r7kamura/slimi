# frozen_string_literal: true

require 'erb'
require 'slim'

RSpec.describe Slimi::ErbConverter do
  describe '#call' do
    subject do
      described_class.new.call(slim)
    end

    let(:slim) do
      <<~'SLIM'
        doctype 5
        html
          head
            title Hello World!
            /! Meta tags
              with long explanatory
              multiline comment
            meta name="description" content="template language"
            /! Stylesheets
            link href="style.css" media="screen" rel="stylesheet" type="text/css"
            link href="colors.css" media="screen" rel="stylesheet" type="text/css"
            /! Javascripts
            script src="jquery.js"
            script src="jquery.ui.js"
            /[if lt IE 9]
              script src="old-ie1.js"
              script src="old-ie2.js"
            css:
              body {
                background-color: red;
              }
          body
            #container
              p Hello
                World!
              p= "dynamic text with\nnewline"
      SLIM
    end

    it 'converts Slim into ERB' do
      expect(ERB.new(subject).result).to eq(Slim::Template.new { slim }.render)
    end

    it 'escapes dynamic output and preserves literal ERB delimiters' do
      erb = described_class.new.call("p= value\n| <% literal %>")
      expect(erb).to eq("<p><%= ::CGI.escapeHTML((value\n).to_s) %></p><%% literal %>")
      expect(ERB.new(erb).result_with_hash(value: '<')).to eq('<p>&lt;</p><% literal %>')
    end
  end
end
