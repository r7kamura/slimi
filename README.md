# Slimi

[Slim](https://github.com/slim-template/slim) template parser that keeps the positions of embedded Ruby code.

It is used by [rubocop-slim](https://github.com/r7kamura/rubocop-slim) to run RuboCop on Slim templates. It can also render templates in the same way as Slim.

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

### Rails

The Railtie registers a handler for `.slim` templates. Rails output buffers, HTML safety and template annotations are still being migrated.

## Differences from Slim

The following features of Slim are not supported:

- Include partials
- Translator/I18n
- Logic-less mode
- Smart text mode
