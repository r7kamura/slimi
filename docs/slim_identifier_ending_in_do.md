# Slim identifier ending in do

Run `bundle exec rspec spec/identifier_ending_in_do_spec.rb` to check these examples. Each level-three heading starts an example. Local variables are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

A Ruby identifier that ends in `do` is not a block. Assignment, output, and non-output references keep that name intact. A sibling after any of these lines stays outside a block.

## Identifiers ending in do

### Original variable ending in do

Slim

```slim
- appelido=10
p= appelido
- appelido
```

HTML

```html
<p>10</p>
```

### Assignment and output of a variable ending in do

Slim

```slim
- credo = 10
p= credo
aside After
```

HTML

```html
<p>10</p><aside>After</aside>
```

### Non-output reference of a variable ending in do

Slim

```slim
- lido = "kept"
- lido
p After
```

HTML

```html
<p>After</p>
```

### Assignment, output, and non-output reference before following siblings

Slim

```slim
section
  - todo = 7
  p= todo
  - todo
  span After
footer Next
```

HTML

```html
<section><p>7</p><span>After</span></section><footer>Next</footer>
```
