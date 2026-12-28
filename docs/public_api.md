# Slimi 1.x public API

Slimi maintains the following behavior across 1.x releases. See the [Slim guide](slim_guide.md) for syntax and the [specification](slim_specification.md) for examples.

## Parsing and compilation

`require 'slimi'` gives you both entry points without requiring Temple or Tilt.

- `Slimi.parse(text, **options)` reads a String without evaluating template Ruby. It returns a `Slimi::ParseResult`. On success, `success?` is true, `document` is a `Slimi::Document` and `errors` is empty. On a Slim syntax or encoding error, `success?` is false, `document` is nil and `errors` contains one or more diagnostics. A non-String input or unknown keyword raises `ArgumentError`.
- `Slimi.compile(source, **options)` returns Ruby source as a String. Running it in the same environment preserves the documented output, including escaping and attribute order. Use a Symbol for `format` (`:html`, `:html4`, `:html5`, `:xhtml` or `:xml`). Unknown options are ignored with a combined warning per compilation.

Recompile cached templates when upgrading Slimi. Generated Ruby can call internal helpers. Its text, variable names, line layout and reuse across versions are outside the guarantee.

## Upgrading from 0.11

- Replace `Slimi::Parser.new(file: path).call(text)` with `result = Slimi.parse(text, filename: path)`. Check `result.success?` before reading `result.document`. On failure, inspect `result.errors`.
- Replace Temple array indexing with `each_child` and checks for node classes such as `Slimi::OutputNode`. For embedded Ruby, use `content_location` and zero-based character columns when indexing a Ruby String.
- Replace `Slimi::Engine.new.call(text)` with `Slimi.compile(text)` and recompile cached templates. Port custom Temple filters separately.
- To render through Tilt, install the `tilt` gem and require `slimi/tilt`.

## Rendering

- With the `tilt` gem installed, `require 'slimi/tilt'`. Use `Slimi::Template.new(path)` or supply the source in a block. Call `render(scope, locals)` to get the rendered string. `Tilt['slimi']` provides the same template class. Slimi also registers `slim`. Other engines may compete for that extension.
- Load Slimi after `Rails::Railtie` for automatic registration of the `.slim` Action View handler. Rails rendering preserves HTML safety, escaping, buffered and streamed output and HTML filename annotations. The handler reports Slim syntax errors at their template locations.

```ruby
require 'slimi/tilt'

template = Slimi::Template.new { 'p = name' }
template.render(Object.new, name: '<Ada>') # => "<p>&lt;Ada&gt;</p>"
```

## Options and precedence

Both entry points accept `attr_list_delims`, `code_attr_delims`, `default_tag`, `file`, `filename`, `implicit_text`, `shortcut`, `smart_text`, `splat_prefix` and `tabsize`. Only smart text mode uses `implicit_text`. Compilation supports the documented rendering options and all existing [extensions](slim_guide.md#9-extensions), including LogicLess (`logic_less: true`). Some accepted keys belong to adapters. Acceptance alone gives no guarantee of an effect in direct compilation.

`Slimi::Parser.options` returns a shared Hash. Configure it at startup. Concurrent updates and per-request changes are outside the guarantee.

| Entry point | How settings apply |
| --- | --- |
| `Slimi.parse`, `Slimi.compile` | Ignore the shared Hash. Pass keywords explicitly to each call. |
| Tilt, Rails | Merge explicit options over the shared Hash. This is a shallow merge. A supplied `shortcut` replaces the entire map. |
| Rails | The template identifier supplies `file`. Rails overrides handler settings for the output buffer, capture, streaming and HTML safety. |

The initial defaults are `tabsize: 4`, matching pairs `()`, `[]` and `{}` for `attr_list_delims`, and shortcuts `#` for `id` and `.` for `class`.

## Reading the syntax tree

Start with `Document#body`. All class names below are relative to `Slimi`.

- Read `Node#location`, `slice` and `children`. Use `each_child` for direct children in source order or `each_descendant` for depth-first preorder, excluding the receiver. Both return an Enumerator without a block and the receiver with a block. The optional `type:` class or module selects matches and lets traversal continue through unmatched ancestors.
- Read `TagNode#name`, `attributes` and `body`. Traversal visits attributes before the body. A parent's location can exclude its children.
- Read `body`, `operator` and `operator_location` on `ControlNode` and `OutputNode`. You can also identify `SlimCommentNode` and `EmbeddedRubyNode` by type. Both `ScriptNode` and `RubyExpressionNode` include `RubyNode`. Expect new node types in future versions.
- For a `RubyNode`, use `ruby_source` for processed Ruby and `content_location.slice` for the original text. For example, the output in `p = user.name` includes the operator in its node slice. Its content slice is `user.name`. Use the location's end offset even when processed Ruby has a different length.

`Location#source.text` preserves the input, including LF, CRLF and lone CR. `slice` returns the original span. End positions are exclusive.

| Unit | Readers |
| --- | --- |
| Lines from 1 | `start_line`, `end_line` |
| Bytes from 0 for `byteslice` | `start_byte_column`, `end_byte_column`, `start_byte_offset`, `end_byte_offset`, `byte_length` |
| Characters from 0 for String indexing | `start_character_column`, `end_character_column`, `start_character_offset`, `end_character_offset`, `character_length` |

Columns start at the line boundary. Offsets start at the beginning of the input. `byte_subrange(range)` returns a location relative to the current span and raises `RangeError` for an out-of-bounds range.

## Diagnostics and exceptions

`Diagnostic` exposes `location`, `message`, `detail` (the description alone), `filename` and `error_class`. Existing classification names are stable. The class can be nil, for example on invalid encoding. Prefer these fields over parsing messages. Exact wording, carets and diagnostic counts may change.

- `filename` takes precedence over `file` for diagnostics. Relative includes still use `file`.
- Compilation raises `TemplateError` for a parse failure. Read the original diagnostic through `diagnostic`.
- Tilt and the Rails handler convert that exception to `Parser::SyntaxError`, keeping the `TemplateError` as `cause` and the file and line in the first backtrace frame. The converted `line` omits the line ending and is empty for `Errors::UnexpectedEosError`.
- Rescue either form with `Errors::SlimSyntaxError`. Both expose `file`, `line_number` (alias `lineno`), `column`, `line` (source text) and `error`. For `"div\n  $"`, the error is on line 2 at character column 2.
- `Errors::BaseError` covers these syntax errors, `Errors::CompileError` (such as missing includes) and `Errors::RenderError` (such as invalid attributes). Ruby syntax and runtime exceptions can propagate separately. In Rails, their line numbers may refer to the generated Ruby source.

## Implementation details

The guarantee covers reading and traversing parsed trees. Node construction, mutation, freezing, array identity and source indexes are internal. So are parser construction and parsing methods on parser instances, parser regular expressions, `Compiler`, `Generator`, generated code helpers, `source_map` and adapter internals. Publicly accessible constants can still refer to implementation details.
