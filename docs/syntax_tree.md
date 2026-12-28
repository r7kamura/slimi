# Slim syntax trees

Use `Slimi.parse(text)` to inspect a template without executing its Ruby. See the [migration guide](migration.md) for the previous Temple interface.

## Locations

A Source retains the original String including a leading BOM and CRLF. A Location spans bytes from its start up to but excluding its end. Lines start at one. Byte and character offsets and columns start at zero. Character counts use Ruby String length. CRLF advances one line and occupies two characters.

```ruby
require 'slimi'

source = Slimi::Source.new("p 日本\r\np \#{name}")
name = source.location.byte_subrange(14...18)
name.slice # => "name"
name.start_character_offset # => 10
name.start_character_column # => 4
```

Use `source.find_encoding_error` before scanning. It returns a Diagnostic at the first invalid byte or an empty span at the start for unsupported encodings. A missing token at EOF can use an empty span at the end.

## Traversal

`children` materializes `each_child`. Both child and descendant iterators return an Enumerator without a block and the receiver with a block. Descendants exclude the receiver and follow depth-first pre-order. Filtering by type still traverses unmatched parents.

```ruby
require 'slimi'

document = Slimi.parse("p = name\n").document
document.each_descendant(type: Slimi::RubyNode) do |node|
  expression = node.content_location
  puts [expression.start_line, expression.start_character_column, expression.slice].inspect
end
```

Tags and embedded blocks visit attributes in source order before their body. A boolean attribute has no child. A valued attribute visits its value once. Interpolated text and strings contain static fragments and interpolations in order. A ruby: block carries one EmbeddedRubyNode covering the original body.

## Slim conventions

The document covers the entire source. Tags span their header through the closing marker, excluding inline and indented bodies. An implicit tag has no name location. Slim's < and > add leading and trailing space.

Unlike Hamli scripts, Slim scripts retain the operator and whitespace markers in `slice`. Supply the Ruby bytes separately in `content_location`. For `= x` and `== x` this is just `x`. The first escapes output. The same distinction applies to `#{x}` and `#{{x}}`. Preserve spaces inside interpolation delimiters. Use `ruby_source` for generation when continuation lines need normalization. Never derive source offsets from that normalized string.

The location and traversal code and tree dump helper adapt [Hamli v1.0.0](https://github.com/r7kamura/hamli/tree/v1.0.0) under its [MIT license](hamli-license.txt).
