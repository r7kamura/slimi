# frozen_string_literal: true

module Slimi
  class Parser
    DELIMITERS = { '(' => ')', '[' => ']', '{' => '}' }.freeze
    OPENING = /[({\[]/
    EMBEDDED_NAMES = /asciidoc|coffee|css|javascript|markdown|rdoc|ruby|sass|scss|textile/
    EMBEDDED_HEADER = /(#{EMBEDDED_NAMES})(?=[^\r\n]*:)/
    HEADER_END = /:(?![^\r\n]*:)/
    private_constant :OPENING, :EMBEDDED_HEADER, :HEADER_END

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
      @delimiters = attr_list_delims || {}
      @opening = @delimiters.equal?(DELIMITERS) ? OPENING : ::Regexp.union(@delimiters.keys)
      @attribute_name = if @delimiters.equal?(DELIMITERS)
                          ATTRIBUTE
                        else
                          %r{[^\s"'<>/=#{::Regexp.escape(@delimiters.flatten.join)}]+}
                        end
      @shortcuts = shortcut || {}
      raise ::ArgumentError, 'empty marker' if splat_prefix.empty? || @shortcuts.key?('') || @delimiters.key?('')

      @splat = splat_prefix == '*' ? SPLAT : /#{::Regexp.escape(splat_prefix)}(?=\S)/
      @marker = shortcut_pattern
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

    def shortcut_pattern
      return /[.#]/ if @shortcuts.equal?(SHORTCUTS)
      return /[.#]/ if @shortcuts.size == 2 && @shortcuts.key?('#') && @shortcuts.key?('.')

      ::Regexp.union(@shortcuts.keys.sort_by { |key| -key.size })
    end

    def location(start, finish = @scanner.pos)
      Location.new(@source, start, finish)
    end

    def token(pattern)
      start = @scanner.pos
      location(start) if @scanner.skip(pattern)
    end

    def error(message, offset = @scanner.pos, error_class: nil)
      message = "#{@filename}: #{message}" if @filename
      throw :syntax_error, ParseResult.new(errors: [Diagnostic.new(location(offset, offset), message, error_class:)])
    end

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
      return true if @scanner.match?(/[a-z_0-9]/) || @scanner.match?(@splat)

      marker = @scanner.check(@marker)
      marker && (!@shortcuts.fetch(marker)[:attr] || @scanner.match?(/#{@marker}-*\p{Word}/))
    end

    def embedded_header(start, name)
      delimiter = @scanner.pos + @scanner.check(/[^\r\n]*:/).bytesize - 1
      attributes = []
      parse_attributes(attributes, terminator: HEADER_END) unless @scanner.match?(/[ \t]*:/)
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
      marker = @scanner.check(@marker)
      if marker
        name = @shortcuts.fetch(marker)[:tag]&.dup || @default_tag
      elsif @scanner.match?(@splat)
        name = @default_tag
      else
        name_location = token(TAG) || error('Unknown line indicator', error_class: Errors::UnknownLineIndicatorError)
        name = name_location.slice
      end
      attributes = shortcuts
      whitespace_control_location = token(/[<>']+/)
      parse_attributes(attributes)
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

    def shortcuts
      attributes = []
      start = @scanner.pos
      while (marker = @scanner.scan(@marker))
        definition = @shortcuts.fetch(marker)
        each_shortcut_attribute(definition, start) do |name, content|
          attributes << ShorthandAttributeNode.new(location(start), name: name.to_s.dup, value: content.to_s.dup)
        end
        start = @scanner.pos
      end
      attributes
    end

    def each_shortcut_attribute(definition, start, &)
      attribute = definition[:attr]
      if attribute
        value = @scanner.scan(%r{(?:\p{Word}|-|/\d+|:[\w-]+)*})
        error('Illegal shortcut', start) if value.empty? && @scanner.match?(@marker)
        if attribute.is_a?(::Proc)
          attribute.call(value).each(&)
        else
          Array(attribute).each { |name| yield name, value }
        end
      end
      definition[:additional_attrs]&.each(&)
    end

    def parse_attributes(attributes, terminator: nil)
      previous = @scanner.pos
      @scanner.skip(/[ \t]*/)
      opening = @scanner.scan(@opening)
      closing = @delimiters[opening]
      loop do
        @scanner.skip(/\s+/) if closing
        return if closing && @scanner.skip(closing)

        start = @scanner.pos
        if (operator = token(@splat))
          expression = closing && @scanner.match?(closing) ? location(@scanner.pos) : ruby_value(closing || terminator)
          attributes << SplatNode.new(location(start), operator_location: operator, content_location: expression)
        elsif (name = token(@attribute_name)) && (closing || @scanner.match?(/[ \t]*=/))
          attributes << attribute(name, closing || terminator)
        elsif closing
          error("Expected attribute or #{closing}", attribute_error_offset, error_class: Errors::AttributeClosingDelimiterNotFoundError)
        else
          @scanner.pos = previous
          return
        end
        previous = @scanner.pos
        return unless closing || @scanner.skip(/[ \t]+/)
      end
    end

    def attribute_error_offset
      return @scanner.pos unless @scanner.eos?

      @source.text.byteindex(/(?<![\r\n])[\r\n]+\z/) || @scanner.pos
    end

    def attribute(name, closing)
      @scanner.skip(/[ \t]*/)
      operator = token(/==?/)
      if operator
        @scanner.skip(/[ \t]*/)
        value = if @scanner.match?(/["']/)
                  string
                else
                  RubyExpressionNode.new(ruby_value(closing))
                end
      end
      span = operator ? location(name.start_byte_offset) : name
      AttributeNode.new(span, name: name.slice, name_location: name, operator_location: operator, value:, escape: !operator || operator.byte_length == 1)
    end

    def ruby_value(closing)
      start = @scanner.pos
      error('Unclosed Ruby expression', attribute_error_offset, error_class: Errors::RubyAttributeClosingDelimiterNotFoundError) unless @ruby.attribute(closing)
      error('Expected Ruby expression', error_class: Errors::InvalidEmptyAttributeError) if @scanner.pos == start
      location(start)
    end

    def unexpected_end(message)
      last = @source.text.byterindex(/[^\r\n]/)
      start = @source.line_starts.reverse_each.find { |offset| offset <= last }
      error(message, start, error_class: Errors::UnexpectedEosError)
    end

    def string
      start = @scanner.pos
      quote = @scanner.getch
      parts = fragments(quote:, limit: @source.text.bytesize)
      unexpected_end('Unclosed attribute string') unless @scanner.skip(quote)
      parts ? InterpolatedStringNode.new(location(start), parts) : StringNode.new(location(start))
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

    def fragments(limit:, quote: nil)
      start = @scanner.pos
      parts = nil
      depth = 0
      while @scanner.pos < limit
        break if quote && depth.zero? && @scanner.match?(quote)

        if @scanner.skip('\\')
          @scanner.getch
        elsif quote && @scanner.skip('{')
          depth += 1
        elsif quote && depth.positive? && @scanner.skip('}')
          depth -= 1
        elsif @scanner.match?('#{')
          first = @scanner.pos
          expression = interpolation(limit)
          unless expression
            unexpected_end('Unclosed attribute string') if quote
            @scanner.pos = limit
            break
          end
          parts ||= []
          parts << TextNode.new(location(start, first)) if first > start
          parts << expression
          start = @scanner.pos
        else
          @scanner.skip(/[^{}#\\'"\r\n]+/) || @scanner.getch
        end
      end
      parts << TextNode.new(location(start)) if parts && @scanner.pos > start
      parts
    end

    def interpolation(limit)
      start = @scanner.pos
      @scanner.skip('#{')
      last = @ruby.interpolation
      return unless last && last <= limit

      raw = @source.text.byteslice(start + 2, 1) == '{' && @source.text.byteslice(last - 2, 1) == '}'
      first = start + (raw ? 3 : 2)
      InterpolationNode.new(location(start), operator_location: location(start, first), content_location: location(first, last - (raw ? 2 : 1)), escape: !raw)
    end
  end
end
