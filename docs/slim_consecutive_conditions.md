# Slim consecutive conditions

Run `bundle exec rspec spec/consecutive_conditions_spec.rb` to check these examples. Each level-three heading starts an example. Local variables are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

Two `if` lines nested in the same tag are evaluated separately. When both conditions are true, both bodies render in order. A false condition skips only its own body. A sibling after the two conditions stays after whichever bodies rendered. Nested `if`/`else` is out of scope.

## Consecutive conditions

### Original consecutive conditionals

Slim

```slim
div
  - if show_first? true
      p The first paragraph
  - if show_first? true
      p The second paragraph
```

HTML

```html
<div><p>The first paragraph</p><p>The second paragraph</p></div>
```

### Both local conditions true keep both paragraphs and the following siblings

Slim

```slim
div
  - if show_first
    p The first paragraph
  - if show_second
    p The second paragraph
  span After
footer Next
```

Local variables

```json
{"show_first":true,"show_second":true}
```

HTML

```html
<div><p>The first paragraph</p><p>The second paragraph</p><span>After</span></div><footer>Next</footer>
```

### First true and second false keep the first paragraph and the following siblings

Slim

```slim
div
  - if show_first
    p The first paragraph
  - if show_second
    p The second paragraph
  span After
footer Next
```

Local variables

```json
{"show_first":true,"show_second":false}
```

HTML

```html
<div><p>The first paragraph</p><span>After</span></div><footer>Next</footer>
```

### First false and second true keep the second paragraph and the following siblings

Slim

```slim
div
  - if show_first
    p The first paragraph
  - if show_second
    p The second paragraph
  span After
footer Next
```

Local variables

```json
{"show_first":false,"show_second":true}
```

HTML

```html
<div><p>The second paragraph</p><span>After</span></div><footer>Next</footer>
```

### Both local conditions false keep only the following siblings

Slim

```slim
div
  - if show_first
    p The first paragraph
  - if show_second
    p The second paragraph
  span After
footer Next
```

Local variables

```json
{"show_first":false,"show_second":false}
```

HTML

```html
<div><span>After</span></div><footer>Next</footer>
```
