# frozen_string_literal: true

require 'slimi/attribute_parser'
require 'slimi/parser_helpers'

module Slimi
  class Parser
    include ParserHelpers

    DELIMITERS = { '(' => ')', '[' => ']', '{' => '}' }.freeze
    EMBEDDED_NAMES = /asciidoc|coffee|css|javascript|markdown|rdoc|ruby|sass|scss|textile/
    EMBEDDED_HEADER = /(#{EMBEDDED_NAMES})(?=[^\r\n]*:)/
    HEADER_END = /:(?![^\r\n]*:)/
    private_constant :EMBEDDED_HEADER, :HEADER_END

    class SyntaxError < Errors::SlimSyntaxError
    end

    SHORTCUTS = { '#' => { attr: 'id' }.freeze, '.' => { attr: 'class' }.freeze }.freeze
    SPLAT = /\*(?=\S)/
    TAG = /\p{Word}(?:[\p{Word}:-]*\p{Word})?/
    ATTRIBUTE = %r{[^\s"'<>/=()\[\]{}]+}

    def self.options
      @options ||= { attr_list_delims: DELIMITERS, shortcut: SHORTCUTS.transform_values(&:dup), tabsize: 4 }
    end

    def initialize(text, attr_list_delims: DELIMITERS, code_attr_delims: DELIMITERS, default_tag: 'div', shortcut: SHORTCUTS, splat_prefix: '*', smart_text: false, implicit_text: true, filename: nil, file: nil, tabsize: 4)
      @tabsize = tabsize
      @smart_text = smart_text
      @implicit_text = smart_text && implicit_text
      @source = Source.new(text)
      @scanner = Scanner.new(@source.text)
      @ruby = RubyScanner.new(@scanner, code_attr_delims || {})
      @filename = filename || file
      @default_tag = default_tag.dup
      @attribute_parser = AttributeParser.new(@source, @scanner, @ruby, filename: @filename, attr_list_delims:, shortcut:, splat_prefix:)
    end

    def parse_text
      catch(:syntax_error) do
        node = text_node(@source.location)
        ParseResult.new(document: Document.new(@source.location, [node]), errors: [])
      end
    end

    def parse
      error = @source.find_encoding_error
      return ParseResult.new(errors: [error]) if error

      catch(:syntax_error) do
        @scanner.start(@tabsize)
        body = trees(-1)
        ParseResult.new(document: Document.new(@source.location, body), errors: [])
      end
    end

    private

    def finish_line
      error('Expected end of line') unless @scanner.finish_line
    end

    def trees(parent)
      indent = @scanner.indent
      body = []
      return body if indent <= parent

      while @scanner.indent == indent
        if @scanner.match?(/</)
          body << text_node(token(/[^\r\n]+/))
          body.concat(nested_body)
        else
          body << tree
        end
      end
      error('Inconsistent indentation', error_class: Errors::MalformedIndentationError) if @scanner.indent > parent
      body
    end

    def tree
      start = @scanner.pos
      if @scanner.match?(/[-=]/)
        script
      elsif @scanner.match?(/[|']/)
        text(token(/[|']/))
      elsif @scanner.skip(%r{/\[(.*?)\][ \t]*(?=\r|\n|\z)})
        condition = @scanner[1].strip
        HtmlCommentNode.new(location(start), nested_body, condition:)
      elsif @scanner.skip('/!')
        @scanner.skip(' ')
        HtmlCommentNode.new(location(start), [text])
      elsif @scanner.skip('/')
        SlimCommentNode.new(location(start, @scanner.scan_block))
      elsif @scanner.skip(/doctype(?=\s|\z)/)
        @scanner.skip(/[ \t]*/)
        type = token(/[^\r\n]+/)
        node = DoctypeNode.new(location(start), type)
        finish_line
        node
      elsif @smart_text && @scanner.match?(/>/)
        text(token(/>/))
      elsif @implicit_text && !smart_tag?
        text(location(start))
      elsif @scanner.skip(EMBEDDED_HEADER)
        embedded_header(start, @scanner[1])
      else
        tag
      end
    end

    def smart_tag?
      @scanner.match?(/[a-z_0-9]/) || @attribute_parser.splat? || @attribute_parser.smart_shortcut?
    end

    def embedded_header(start, name)
      delimiter = @scanner.pos + @scanner.check(/[^\r\n]*:/).bytesize - 1
      attributes = []
      @attribute_parser.parse_into(attributes, terminator: HEADER_END) unless @scanner.match?(/[ \t]*:/)
      unexpected_end('Unclosed attribute string') if @scanner.pos > delimiter
      @scanner.pos = delimiter + 1
      embedded(start, name, attributes)
    end

    def embedded(start, name, attributes)
      header = location(start)
      @scanner.skip(/[ \t]*/)
      first = @scanner.pos
      last = @scanner.scan_block
      if first < last && [10, 13].include?(@source.text.getbyte(first))
        first += @source.text.byteslice(first, 2) == "\r\n" ? 2 : 1
      end
      content = location(first, last)
      child = embedded_body(name, content)
      EmbeddedNode.new(header, [child], attributes:, name:, name_location: location(start, start + name.bytesize))
    end

    def embedded_body(name, content)
      return EmbeddedRubyNode.new(content) if name == 'ruby'

      text_node(content)
    end

    def nested_body
      parent = @scanner.indent
      finish_line
      trees(parent)
    end

    def script
      start = @scanner.pos
      operator_location = token(/-|==?/)
      control = operator_location.slice == '-'
      whitespace_control_location = token(/[<>]+/) unless control
      @scanner.skip(/[ \t]*/)
      first = @scanner.pos
      last = @ruby.script || unexpected_end('Expected continuation')
      content_location = location(first, last)
      if control
        ControlNode.new(location(start), nested_body, content_location:, operator_location:)
      else
        OutputNode.new(location(start), nested_body, content_location:, operator_location:, whitespace_control_location:, escape: operator_location.byte_length == 1)
      end
    end

    def tag
      start = @scanner.pos
      if (shortcut = @attribute_parser.shortcut)
        name = shortcut[:tag]&.dup || @default_tag
      elsif @attribute_parser.splat?
        name = @default_tag
      else
        name_location = token(TAG) || error('Unknown line indicator', error_class: Errors::UnknownLineIndicatorError)
        name = name_location.slice
      end
      attributes = @attribute_parser.shortcuts
      whitespace_control_location = token(/[<>']+/)
      @attribute_parser.parse_into(attributes)
      last = @scanner.pos
      @scanner.skip(/[ \t]*/)
      self_closing_location = token('/')
      header = location(start, self_closing_location ? @scanner.pos : last)
      TagNode.new(header, tag_body(self_closing_location, last), name:, name_location:, attributes:, whitespace_control_location:, self_closing_location:)
    end

    def tag_body(closed, start)
      if closed
        finish_line
        []
      elsif @scanner.line_end?
        nested_body
      elsif @scanner.skip(/:[ \t]*/)
        [tag]
      elsif @scanner.match?(/=/)
        [script]
      else
        @scanner.pos = start + 1 if @scanner.pos > start
        [text]
      end
    end

    def text(operator = nil)
      @scanner.skip(' ') if operator
      first = @scanner.pos
      text_node(location(first, @scanner.scan_block), operator)
    end

    def text_node(content_location, operator = nil)
      resume = @scanner.pos
      @scanner.pos = content_location.start_byte_offset
      parts = fragments(limit: content_location.end_byte_offset)
      @scanner.pos = resume
      span = operator ? location(operator.start_byte_offset, content_location.end_byte_offset) : content_location
      if parts
        InterpolatedTextNode.new(span, parts, content_location:, operator_location: operator)
      else
        TextNode.new(span, content_location:, operator_location: operator)
      end
    end
  end
end
