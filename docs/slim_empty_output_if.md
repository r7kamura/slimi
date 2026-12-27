# Slim empty output if

Run `bundle exec rspec spec/empty_output_if_spec.rb` to check these examples. Each level-three heading starts an example. Local variables are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

An output `if` with no nested body renders nothing. An output `if` whose only nested line is a Slim comment also renders nothing. A sibling after either of these lines stays in the HTML. The same output `if` without that sibling renders the empty string.

## Empty output if

### Empty output if before a following sibling

Slim

```slim
= if ready
footer Next
```

Local variables

```json
{"ready":true}
```

HTML

```html
<footer>Next</footer>
```

### Comment-only output if before a following sibling

Slim

```slim
= if ready
  / omitted
footer Next
```

Local variables

```json
{"ready":true}
```

HTML

```html
<footer>Next</footer>
```
