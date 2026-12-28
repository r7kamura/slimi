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

`Slimi::Engine` raises `Slimi::Parser::SyntaxError`, which you can rescue as `Slimi::Errors::SlimSyntaxError` or `Slim::Parser::SyntaxError`. Rescue `Slimi::InvalidAttributeNameError` as `Slim::InvalidAttributeNameError`. Prefer rescue clauses to comparisons of class names. Loading Slimi's errors defines `Slim` and a minimal `Slim::Parser` even without the Slim gem. Require Slim explicitly if you need its implementation.

`Slimi::Errors::BaseError` and `Slimi::Errors::RenderError` are now modules. Existing rescue clauses work. Replace direct construction or subclassing with a concrete exception class.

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

## Check consumers

1. Update scripts that read `slimi parse`. It pretty-prints Ruby objects and the output can change. Use the Ruby API for structured input to other tools.
2. Check the dependency constraints of lint plugins before updating the lockfile. Compare extracted Ruby ranges on templates with interpolation and multibyte text.
3. Pass a symbol such as `format: :html`. String formats raise `ArgumentError`. Keep `Slimi::Engine.new(options).call(source)` for Ruby generation. Compare rendered HTML for your own templates, including escaping and whitespace. See the [Tilt and Rails examples](../README.md#tilt) and [known differences from Slim](slim_specification.md#known-differences).
