# frozen_string_literal: true

require 'erb'
require 'slim'
require 'slim/erb_converter'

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
      expected = Slim::ERBConverter.new.call(slim)
      expect(subject).to eq(expected)
      expect(ERB.new(subject).result).to eq(ERB.new(expected).result)
    end

    context 'with a helper that returns the block content' do
      def helper
        yield
      end

      let(:unsafe) do
        '<&'
      end

      def render(template)
        ERB.new(described_class.new.call(template)).result(binding)
      end

      it 'only outputs the escaped helper result' do
        expect(render("= helper do\n  == unsafe")).to eq('&lt;&amp;')
      end

      it 'outputs an explicitly unescaped result once' do
        expect(render("== helper do\n  == unsafe")).to eq('<&')
      end

      it 'preserves literal ERB delimiters inside the block' do
        expect(render("== helper do\n  | <% literal %>")).to eq('<% literal %>')
      end

      it 'keeps nested output in the enclosing capture' do
        expect(render("= helper do\n  p\n    == helper do\n      == unsafe")).to eq('&lt;p&gt;&lt;&amp;&lt;/p&gt;')
      end
    end

    it 'escapes dynamic output and preserves literal ERB delimiters' do
      erb = described_class.new.call("p= value\n| <% literal %>")
      expect(erb).to eq("<p><%= ::Temple::Utils.escape_html((value)) %>\n</p><%% literal %>\n")
      expect(ERB.new(erb).result_with_hash(value: '<')).to eq("<p>&lt;\n</p><% literal %>\n")
    end
  end
end
