# Condition with a when string

Run `bundle exec rspec spec/condition_when_string_spec.rb` to check these examples. Each level-three heading starts an example. Local variables are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

A string `'when'` inside an `unless` condition is Ruby, not a `case`/`when` branch. When the `unless` condition is true, the following body renders after the body of the preceding `if`. When it is false, that body is skipped. Spaces after the text pipe stay in the HTML, including a leading space on the body that continues from the preceding `if`.

## When string in an unless condition

### Original unless with a when string in the condition

Slim

```slim
- if true
  | Hello

- unless 'when' == nil
  |  world
```

HTML

```html
Hello world
```

### True unless keeps the spaced body after the first if

Slim

```slim
- if show_first
  | Hello

- unless 'when' == missing
  |  world
footer Next
```

Local variables

```json
{"show_first":true,"missing":null}
```

HTML

```html
Hello world<footer>Next</footer>
```

### False unless skips the spaced body after the first if

Slim

```slim
- if show_first
  | Hello

- unless 'when' == 'when'
  |  world
footer Next
```

Local variables

```json
{"show_first":true}
```

HTML

```html
Hello<footer>Next</footer>
```

### False first if keeps the leading space of the following body

Slim

```slim
- if show_first
  | Hello

- unless 'when' == missing
  |  world
footer Next
```

Local variables

```json
{"show_first":false,"missing":null}
```

HTML

```html
 world<footer>Next</footer>
```

### Body without an extra space joins Hello and world

Slim

```slim
- if true
  | Hello

- unless 'when' == nil
  | world
```

HTML

```html
Helloworld
```
