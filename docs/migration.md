# Migrating from Slimi 0.11 to v1

The [previous implementation](https://github.com/r7kamura/slimi/tree/50b82e92815c9f44f26e60c6c6c99d4ff70744ef) and this unreleased implementation both report 0.11.0. Check the Git revision in your lockfile when testing a checkout. Keep the previous lockfile so you can restore it after the trial.

## Replace Temple traversal

Previously, `Slimi::Parser.new.call(source)` returned nested Temple arrays. For `p = user.name`, a `[:slimi, :position, 4, 13, ...]` wrapper identified the Ruby expression. Replace array matching and Temple filters with typed traversal.

```ruby
require 'slimi'

source = "p = user.name\n"
result = Slimi.parse(source)
raise result.errors.first.message unless result.success?

result.document.each_descendant(type: Slimi::RubyNode) do |node|
  span = node.content_location
  p [node.class, span.start_byte_offset, span.end_byte_offset, span.slice]
end
```

```text
[Slimi::OutputNode, 4, 13, "user.name"]
```

Filter on `Slimi::OutputNode` for output alone. Use `node.location` for the whole node including `=`. For editor replacements use `content_location` and `String#byteslice`. A multibyte character before an expression makes character and byte offsets diverge. See [locations and traversal](syntax_tree.md).

## Handle invalid input

Read diagnostics before accessing the document. Both diagnostics and engine syntax errors count lines from one and character columns from zero. Remove any adjustment that subtracts one from `error.column`.

When switching from Slim, update rescue clauses to use Slimi's classes. Loading Slimi alone leaves `::Slim` undefined.

- Rescue `Slimi::Errors::SlimSyntaxError` for syntax errors raised by the engine, including `Slimi::Parser::SyntaxError`.
- Rescue `Slimi::Errors::CompileError` for invalid control flow, disabled embedded engines and missing includes.
- Rescue `Slimi::Errors::RenderError` for rendering errors such as `Slimi::InvalidAttributeNameError` and `Slimi::Errors::MultipleAttributesError`.
- Rescue `Slimi::Errors::BaseError` for these groups. It inherits from `StandardError`. Exceptions from application code can still propagate separately.

```ruby
require 'slimi'

result = Slimi.parse("%p\n")
result.errors.each do |error|
  p [error.location.start_line, error.location.start_character_column, error.message]
end
```

```text
[1, 0, "Unknown line indicator"]
```

## Replace the command line and ERB conversion

The `slimi` executable, `Slimi::Cli` and `Slimi::Command` have been removed. Use the Ruby API with trusted templates.

```ruby
require 'slimi'

source = STDIN.read
result = Slimi.parse(source)
abort result.errors.first.message unless result.success?
ruby = Slimi.compile(source, file: 'input.slim')
print eval(ruby, binding, 'input.slim')
```

Write `ruby` to a file for compiled output. Slimi no longer generates ERB. If you need ERB files, use the slim gem separately with `require 'slim/erb_converter'` and `Slim::ERBConverter.new.call(source)`. Recompile cached templates before removing Temple.

## Configure each template

Replace Temple class and thread options (`set_options`, `with_options` and `thread_options`) and extension requires with explicit options. Pass embedded engine options directly, for example `Slimi.compile(source, disable_engines: [:javascript])`.

| Former require | Options |
| --- | --- |
| `slimi/include` | `include_dirs: [Dir.pwd, '.']` |
| `slimi/logic_less` | `logic_less: true` |
| `slimi/smart` | `smart_text: true` |
| `slimi/translator` | `tr: true, tr_fn: '::Slimi::Translator.i18n_text'` |

Load your translation backend first. Keep `require 'slimi/translator'` for the I18n helpers only. For GetText or FastGettext use `tr_fn: '::GetText._'` or `tr_fn: '::FastGettext::Translation._'` with `tr: true`.

```ruby
require 'slimi'

options = { smart_text: true }
Slimi.compile('p <&', **options)
Slimi::Engine.new(options).call('p <&')
Slimi::RailsTemplateHandler.new(**options)
```

Rails registers a default handler automatically. To customize it, register your instance with `ActionView::Template.register_template_handler(:slim, handler)` after the default registration.

For Tilt, add `gem 'tilt'` to your Gemfile and run `bundle install`. The adapter registers both .slim and .slimi.

```ruby
require 'slimi/tilt'

Slimi::Template.new(smart_text: true) { 'p = name' }.render(Object.new, name: 'A&B')
```

## Check consumers

1. Replace scripts that read `slimi parse` with `Slimi.parse(source).document` after checking for diagnostics.
2. Check the dependency constraints of lint plugins before updating the lockfile. Compare extracted Ruby ranges on templates with interpolation and multibyte text.
3. Pass a symbol such as `format: :xml`. String formats raise `ArgumentError`. Keep `Slimi::Engine.new(options).call(source)` for Ruby generation. Compare rendered HTML for your own templates, including escaping and whitespace. See the [Tilt and Rails examples](../README.md#tilt) and [known differences from Slim](slim_specification.md#known-differences).
