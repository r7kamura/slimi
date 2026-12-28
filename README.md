# Slimi

[Slim](https://github.com/slim-template/slim) template parser that keeps the positions of embedded Ruby code.

It is used by [rubocop-slim](https://github.com/r7kamura/rubocop-slim) to run RuboCop on Slim templates. It can also render templates in the same way as Slim.

See the [Slim specification](docs/slim_specification.md) for executable examples and the [syntax tree guide](docs/syntax_tree.md) for the parser API.

## Installation

Install the gem and add to the application's Gemfile by executing:

```
bundle add slimi
```

If bundler is not being used to manage dependencies, install the gem by executing:

```
gem install slimi
```

## Usage

### Parser

Use `Slimi.parse` to inspect a typed syntax tree and diagnostics.

```ruby
require 'slimi'

result = Slimi.parse("p = user.name\n")
output = result.document.each_descendant(type: Slimi::OutputNode).first
output.content_location.slice # => "user.name"
```

### Rendering

`Slimi::Engine.new(options).call(source)` returns Ruby source. The compiler visits the parsed document and uses a generator to emit the rendering code. Unsupported constructs raise `Slimi::UnsupportedFeatureError`.

```ruby
ruby = Slimi::Engine.new.call('p = 1 + 1')
eval(ruby) # => "<p>2</p>"
```

### Syntax errors

Syntax errors have the line number and the column.

```ruby
begin
  Slimi::Engine.new(file: 'example.slim').call(<<~SLIM)
    div
        p a
      p b
  SLIM
rescue Slimi::Errors::SlimSyntaxError => e
  e.line_number # => 3
  e.column # => 3
  puts e.message
end
```

```
MalformedIndentationError at example.slim:3:3
  p b
  ^
```

### CLI

The `slimi` command reads a Slim template from STDIN and converts it.

```console
$ echo 'p = 1 + 1' | slimi render
<p>2</p>
```

| Command         | Output            |
| --------------- | ----------------- |
| `slimi compile` | Ruby              |
| `slimi erb`     | ERB               |
| `slimi parse`   | Typed syntax tree |
| `slimi render`  | HTML              |

### Partials and embedded languages

Load `slimi/include` to enable `include header`, or pass `include_dirs: ["views"]` to enable it for a single template. Slimi reads partials at compile time. Files ending in .slim use Slim syntax. Other files support text interpolation. Use trusted templates only.

AsciiDoc, CoffeeScript, Markdown, RDoc, Sass, SCSS and Textile use Tilt. Install the corresponding renderer separately. Pass renderer options by name, for example `markdown: { auto_ids: false }` for Kramdown.

### Tilt

```ruby
require 'slimi/tilt'

Tilt['slimi'].new(format: :html) { 'input(disabled value=name)' }.render(Object.new, name: 'A&B')
# => '<input disabled value="A&amp;B">'
```

`Slimi::Template` accepts Tilt locals and `outvar`. The default format is XHTML. Set `format: :html` for minimized boolean attributes and HTML void tags. Set `use_html_safe: true` to trust values marked as HTML safe.

### Rails

The Railtie registers a handler for `.slim` templates. It writes to the Action View output buffer and respects HTML-safe values. With Rails template annotations enabled, it wraps HTML views in filename comments.

### Optional modes

Load an extension before compiling templates to enable its defaults. You can also pass options directly to a template.

| Extension | Behavior |
| --- | --- |
| `require 'slimi/logic_less'` | Looks up names in the rendering scope. Set `logic_less: false` to use Ruby expressions. |
| `require 'slimi/smart'` | Recognizes implicit and `>` text, preserves entities and adds line breaks around tags. |
| `require 'slimi/translator'` | Detects I18n, GetText or FastGettext when already loaded. Use `tr: true, tr_fn: 'MyTranslator.translate'` for a custom translator. |

Use `Slimi::Engine.with_options` to scope settings to a block. Translation runs at render time by default. Set `tr_mode: :static` to translate during compilation.

### Command options

The executable also accepts Slim-style flags, for example `slimi --locals '{"name":"Ruby"}' input.slim output.html`. Use `slimi --help` for the full list. Only use trusted templates and arguments. Ruby hash locals and `--option` values can execute Ruby code.

Loading `slimi/tilt` registers both `.slimi` and `.slim`. If multiple engines register `.slim`, the last registration takes precedence.
