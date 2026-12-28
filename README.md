# Slimi

Slimi parses and compiles [Slim](https://github.com/slim-template/slim) templates in Ruby. It tracks the location of embedded Ruby so tools such as [rubocop-slim](https://github.com/r7kamura/rubocop-slim) can inspect the original source.

## Trying v1

This guide covers the unreleased v1 candidate. Use Ruby 3.3 or later. From this checkout, run `bundle install` and use `bundle exec` for the examples below. If you use the Temple parser API, start with the [migration guide](docs/migration.md).

## Syntax tree

A Rails view in app/views/posts/show.html.slim might look like this.

```slim
article
  h1 = @post.title
  p = @post.body
```

This simplified tree shows zero-based byte ranges with exclusive ends. The document includes the final newline. Each tag covers its header and each output includes the operator.

```text
Document (0...44)
└── TagNode "article" (0...7)
    ├── TagNode "h1" (10...12)
    │   └── OutputNode (13...26)
    │       └── content "@post.title" (15...26)
    └── TagNode "p" (29...30)
        └── OutputNode (31...43)
            └── content "@post.body" (33...43)
```

Learn to write templates in the [Slim guide](docs/slim_guide.md), check exact output in the [executable specification](docs/slim_specification.md) or explore [tree traversal](docs/syntax_tree.md).

## Performance

We compared Slim 5.2.2 and Slimi at [f7e7acd](https://github.com/r7kamura/slimi/tree/f7e7acdb1224330d21f36284ee02320be690724e) on a [post index](benchmark/templates/typical.slim) with three posts, using Ruby 4.1.0 with YJIT enabled.

```text
Throughput (higher is faster)

Parse    Slim   ██                           1.00×
         Slimi  ███████████▍                 5.76×

Compile  Slim   ██                           1.00×
         Slimi  ████████████████████████████ 14.23×

Render   Slim   ██                           1.00×
         Slimi  ██▌                          1.28×
```

Compilation includes parsing. Rendering reuses compiled templates. See [detailed results](docs/performance.md) for all eight templates, the previous Slimi implementation and runs with YJIT disabled.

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

The command also accepts Slim-style flags. Use `bundle exec slimi --help` for file arguments, locals and compilation options. See [CLI differences](docs/slim_specification.md#known-differences).

### Tilt

```ruby
require 'slimi/tilt'

Tilt['slimi'].new(format: :html) { 'input(disabled value=name)' }.render(Object.new, name: 'A&B')
# => '<input disabled value="A&amp;B">'
```

`Slimi::Template` accepts Tilt locals and `outvar`. The default format is XHTML. Use symbols such as `format: :xml`. Strings raise `ArgumentError`. Set `format: :html` for minimized boolean attributes and HTML void tags. Set `use_html_safe: true` to trust values marked as HTML safe.

### Rails

The Railtie registers a handler for `.slim` templates. It writes to the Action View output buffer and respects HTML-safe values. With Rails template annotations enabled, it wraps HTML views in filename comments.

## Compatibility

Slimi targets Slim syntax, byte-for-byte output and the template positions of failures. Slimi leaves the `Slim` namespace untouched. Use Slimi's own [exception classes](docs/migration.md#handle-invalid-input) in rescue clauses.

See the [Slim comparison](docs/slim_specification.md#compatibility-with-slim) for known differences, tested extensions and unverified environments. Check [migration steps](docs/migration.md) before switching an existing application.
