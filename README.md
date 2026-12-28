# Slimi

[Slim](https://github.com/slim-template/slim) template parser that keeps the positions of embedded Ruby code.

It is used by [rubocop-slim](https://github.com/r7kamura/rubocop-slim) to run RuboCop on Slim templates. It can also render templates in the same way as Slim.

See the [Slim specification](docs/slim_specification.md) for executable examples and the [syntax tree guide](docs/syntax_tree.md) for the parser API.

## Performance

We compared Slim 5.2.2 and Slimi at [8dfdae8](https://github.com/r7kamura/slimi/tree/8dfdae8) on a [post index](benchmark/templates/typical.slim) with three posts, using Ruby 4.1.0 with YJIT enabled.

```text
Throughput (higher is faster)

Parse    Slim   █▊                           1.00×
         Slimi  ██████████▌                  5.92×

Compile  Slim   █▊                           1.00×
         Slimi  ████████████████████████████ 15.71×

Render   Slim   █▊                           1.00×
         Slimi  ██▏                          1.21×
```

Compilation includes parsing. Rendering reuses compiled templates. See [detailed results](docs/performance.md) for all eight templates, the previous Slimi implementation and runs with YJIT disabled.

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

### Tilt

```ruby
require 'slimi/tilt'

Tilt['slimi'].new(format: :html) { 'input(disabled value=name)' }.render(Object.new, name: 'A&B')
# => '<input disabled value="A&amp;B">'
```

`Slimi::Template` accepts Tilt locals and `outvar`. The default format is XHTML. Set `format: :html` for minimized boolean attributes and HTML void tags. Set `use_html_safe: true` to trust values marked as HTML safe.

### Rails

The Railtie registers a handler for `.slim` templates. It writes to the Action View output buffer and respects HTML-safe values. With Rails template annotations enabled, it wraps HTML views in filename comments.

## Differences from Slim

The following features of Slim are not supported:

- Include partials
- Translator/I18n
- Logic-less mode
- Smart text mode
