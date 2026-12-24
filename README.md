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

`Slimi::Parser` converts a Slim template into a [Temple](https://github.com/judofyr/temple) expression.

```ruby
require 'slimi'

source = "p = user.name\n"
pp Slimi::Parser.new.call(source)
```

```ruby
[:multi,
 [:html,
  :tag,
  "p",
  [:html, :attrs],
  [:slimi,
   :position,
   4,
   13,
   [:slimi, :output, true, "user.name", [:multi, [:newline]]]]]]
```

`[:slimi, :position, 4, 13, ...]` means that the Ruby code is at `source[4...13]`.

### Syntax errors

Syntax errors have the line number and the column.

```ruby
begin
  Slimi::Parser.new(file: 'example.slim').call(<<~SLIM)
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
| `slimi parse`   | Temple expression |
| `slimi render`  | HTML              |

### Rails

Just add `slimi` to your Gemfile, and `app/views/**/*.slim` are rendered by Slimi. `config.action_view.annotate_rendered_view_with_filenames` is also supported.

## Differences from Slim

The following features of Slim are not supported:

- Dynamic tags (e.g. `*{ tag: 'a' }`)
- Include partials
- Translator/I18n
- Logic-less mode
- Smart text mode
