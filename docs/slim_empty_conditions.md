# Slim empty conditions

Run `bundle exec rspec spec/empty_conditions_spec.rb` to check these examples. Each level-three heading starts an example. Local variables are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

An `if` or `unless` with no nested body renders nothing. An `if` whose only nested line is a Slim comment also renders nothing. A sibling after any of these branches stays in the HTML. The same branch without that sibling renders the empty string.

## Empty conditions

### Empty if before a following sibling

Slim

```slim
- if visible
aside After
```

Local variables

```json
{"visible":true}
```

HTML

```html
<aside>After</aside>
```

### Empty unless before a following sibling

Slim

```slim
- unless hidden
aside After
```

Local variables

```json
{"hidden":true}
```

HTML

```html
<aside>After</aside>
```

### Comment-only if before a following sibling

Slim

```slim
- if visible
  / skip this
aside After
```

Local variables

```json
{"visible":true}
```

HTML

```html
<aside>After</aside>
```
