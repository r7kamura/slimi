# Slim guide

Each Slim example pairs a complete Slim template with its HTML using the default XHTML format. Run `bundle exec slimi render` with the template on standard input. Render only trusted templates because they execute Ruby.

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

Use a symbol for the format. For XML, pass `format: :xml`. A string such as `"xml"` raises `ArgumentError`. XHTML is the default. HTML minimizes boolean attributes and omits the closing slash on void elements.

```ruby
require 'slimi'

source = 'input disabled=true'
p eval(Slimi::Engine.new.call(source))
p eval(Slimi::Engine.new(format: :html).call(source))
```

```text
"<input disabled=\"\" />"
"<input disabled>"
```

## Extensions

Load extensions before compiling templates. Each one changes engine settings for the process.

| Require | Effect |
| --- | --- |
| `slimi/include` | Search for includes from the working directory. Set `include_dirs` to choose other directories. |
| `slimi/logic_less` | Enable logic-less sections. |
| `slimi/smart` | Enable smart text. |
| `slimi/translator` | Enable translation with a previously loaded I18n, GetText or FastGettext backend. |

For `markdown:` and `asciidoc:`, install the corresponding Tilt converters in your application. See the [comparison with Slim](slim_specification.md#compatibility-with-slim) for the tested scope.

## Using Slimi

### Rendering

`Slimi::Engine.new(options).call(source)` returns Ruby source. The compiler visits the parsed document and emits Ruby through the generator. Unsupported constructs raise `Slimi::UnsupportedFeatureError`.

```ruby
require 'slimi'

ruby = Slimi::Engine.new.call('p = 1 + 1')
eval(ruby) # => "<p>2</p>"
```

### Syntax errors

Check `result.success?` before walking the document. Parser diagnostics in `result.errors` use one-based lines and zero-based character columns. Engine syntax errors use the same coordinates.

```ruby
require 'slimi'

begin
  Slimi::Engine.new(file: 'example.slim').call(<<~SLIM)
    div
        p a
      p b
  SLIM
rescue Slimi::Errors::SlimSyntaxError => e
  e.line_number # => 3
  e.column # => 2
  puts e.message
end
```

```
example.slim: Inconsistent indentation at example.slim:3:2
  p b
  ^
```

### CLI

The `slimi` command reads a Slim template from STDIN and converts it.

```console
$ echo 'p = 1 + 1' | bundle exec slimi render
<p>2</p>
```

| Command         | Output            |
| --------------- | ----------------- |
| `slimi compile` | Ruby              |
| `slimi erb`     | ERB               |
| `slimi parse`   | Typed syntax tree |
| `slimi render`  | HTML              |

The command also accepts Slim-style flags. Use `bundle exec slimi --help` for file arguments, locals and compilation options. See [CLI differences](slim_specification.md#known-differences).

### Tilt

```ruby
require 'slimi/tilt'

Tilt['slimi'].new(format: :html) { 'input(disabled value=name)' }.render(Object.new, name: 'A&B')
# => '<input disabled value="A&amp;B">'
```

`Slimi::Template` accepts Tilt locals and `outvar`. The default format is XHTML. Use symbols such as `format: :xml`. Strings raise `ArgumentError`. Set `format: :html` for minimized boolean attributes and HTML void tags. Set `use_html_safe: true` to trust values marked as HTML safe.

### Rails

The Railtie registers a handler for `.slim` templates. It writes to the Action View output buffer and respects HTML-safe values. With Rails template annotations enabled, it wraps HTML views in filename comments.
