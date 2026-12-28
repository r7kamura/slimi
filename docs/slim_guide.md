# Slim guide

Each Slim example pairs a complete Slim template with its HTML using the default XHTML format. Render only trusted templates because they execute Ruby.

## Elements and nesting

Start with a tag name. Indent children and align siblings. A space after a tag starts inline text. Use `#` for an ID and `.` for a class. Both imply `div` when you omit the tag.

```slim
#feed
  article.post
    h1 News
    p Updated today
```

```html
<div id="feed"><article class="post"><h1>News</h1><p>Updated today</p></article></div>
```

## Text and comments

Use `|` to start a text line. A slash hides the indented block. Use `/!` to keep a comment in the HTML.

```slim
p
  | Published
  /
    span Draft
/! End
```

```html
<p>Published</p><!--End-->
```

## Attributes

Group attributes in parentheses. Quote literal values and leave Ruby expressions unquoted. A false boolean attribute disappears. A true one has an empty value by default.

```slim
- label = "A&B"
input(type="text" value=label disabled=true required=false)
```

```html
<input disabled="" type="text" value="A&amp;B" />
```

Use `*` to expand a hash of attributes.

```slim
- attrs = { href: "/posts" }
a*attrs All posts
```

```html
<a href="/posts">All posts</a>
```

## Ruby and escaping

Use `-` to run Ruby and `=` to insert its result. Indentation closes a block. Omit the Ruby `end`.

```slim
ul
  - ["A&B", "C"].each do |name|
    li = name
```

```html
<ul><li>A&amp;B</li><li>C</li></ul>
```

Inside text, `#{...}` escapes HTML too. Only use `==` or `#{{...}}` for trusted HTML.

```slim
- badge = "<b>New</b>"
p Label: #{badge}
p == badge
```

```html
<p>Label: &lt;b&gt;New&lt;/b&gt;</p><p><b>New</b></p>
```

## Whitespace

Indentation alone adds no space between siblings. Place `<` after a tag name for a leading space and `>` for a trailing space.

```slim
p
  | Read
  a<> href="/guide" the guide
  | first.
```

```html
<p>Read <a href="/guide">the guide</a> first.</p>
```

## Embedded code

Use `ruby:` for several lines of Ruby. The [embedded examples](slim_specification.md#slim-comments-doctypes-and-embedded-engines) also show JavaScript and CSS.

```slim
ruby:
  count = 3
  total = count * 2
p = total
```

```html
<p>6</p>
```

See the [specification](slim_specification.md) for exact output and [compatibility limits](slim_specification.md#compatibility-with-slim).

## Output format

`Slimi.compile` returns Ruby source. Use a symbol for the format. For XML, pass `format: :xml`. A string such as `"xml"` raises `ArgumentError`. XHTML is the default. HTML minimizes boolean attributes and omits the closing slash on void elements.

```ruby
require 'slimi'

source = 'input disabled=true'
p eval(Slimi.compile(source))
p eval(Slimi.compile(source, format: :html))
```

```text
"<input disabled=\"\" />"
"<input disabled>"
```

## Extensions

Rails and Tilt use `Slimi::Parser.options` as defaults. Explicit options replace whole values, including the entire `shortcut` map. Direct calls to `Slimi.compile` and `Slimi.parse` ignore these global settings.

Pass options to `Slimi.compile` for each template.

| Extension | Options |
| --- | --- |
| Includes | `include_dirs: [Dir.pwd, '.']` |
| Logic-less mode | `logic_less: true` |
| Smart text | `smart_text: true` |
| Translation | `tr: true, tr_fn: '::Slimi::Translator.i18n_text'` |

For translation, load I18n and require `slimi/translator`. For `markdown:` and `asciidoc:`, install Tilt and the corresponding converter.

## Parsing

`Slimi.parse` builds a syntax tree without executing Ruby. Check `result.success?` before traversing it.

```ruby
require 'slimi'

result = Slimi.parse("p = user.name\n")
abort result.errors.first.message unless result.success?
output = result.document.each_descendant(type: Slimi::OutputNode).first
puts output.content_location.slice
```

```text
user.name
```

The output node's location includes the operator. Its `content_location` spans just the Ruby expression. Use `String#byteslice` with the zero-based byte offsets and exclude the end offset.

The location, traversal and tree dump code adapts [Hamli v1.0.0](https://github.com/r7kamura/hamli/tree/v1.0.0) under its [MIT license](../LICENSE.txt).

## Errors

Parser diagnostics in `result.errors` and syntax errors from `Slimi.compile` use one-based lines and zero-based character columns. Slimi defines its own exceptions under `Slimi::Errors`.

- `Slimi.compile` raises `Slimi::TemplateError` with the original diagnostic. Rails and Tilt raise `Slimi::Parser::SyntaxError` with the template filename.
- `SlimSyntaxError` reports invalid syntax.
- `CompileError` covers missing includes and disabled engines.
- `RenderError` covers invalid attribute names and duplicate attributes.

## Tilt

Add `gem 'tilt'` to your Gemfile and run `bundle install` to render with locals through Tilt.

```ruby
require 'slimi/tilt'

template = Tilt['slimi'].new(format: :html) { 'input(disabled value=name)' }
puts template.render(Object.new, name: 'A&B')
```

```html
<input disabled value="A&amp;B">
```
