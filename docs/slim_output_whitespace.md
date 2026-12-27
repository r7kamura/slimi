# Slim output whitespace

Run `bundle exec rspec spec/output_whitespace_spec.rb` to check these examples. Each level-three heading starts an example. Local variables are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

`=>` and `==>` append one trailing space after the output. `=` and `==` do not. A following `!` makes that space visible. Nested output keeps the space inside the parent tag. Output written immediately after a tag puts the space after the closing tag.

## Output

### Nested escaped output with a trailing space

Slim

```slim
section
  => greeting
  | !
```

Local variables

```json
{"greeting":"Hi & bye"}
```

HTML

```html
<section>Hi &amp; bye !</section>
```

### Escaped output with a trailing space after a tag

Slim

```slim
aside=> greeting
| !
```

Local variables

```json
{"greeting":"Hi & bye"}
```

HTML

```html
<aside>Hi &amp; bye</aside> !
```

### Nested raw output with a trailing space

Slim

```slim
section
  ==> snippet
  | !
```

Local variables

```json
{"snippet":"<i>Hi</i>"}
```

HTML

```html
<section><i>Hi</i> !</section>
```

### Raw output with a trailing space after a tag

Slim

```slim
aside==> snippet
| !
```

Local variables

```json
{"snippet":"<i>Hi</i>"}
```

HTML

```html
<aside><i>Hi</i></aside> !
```
