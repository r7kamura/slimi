# Slim control loop

Run `bundle exec rspec spec/control_loop_spec.rb` to check these examples. Each level-three heading starts an example. Local variables are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

A control line such as `- 3.times` repeats the nested body. The `do` keyword is optional. A sibling after the loop stays outside the repeated body, including when the loop runs zero times.

## Control loops

### Nested tags repeated by times with do

Slim

```slim
section
  - 3.times do
    em Item
  p After
```

HTML

```html
<section><em>Item</em><em>Item</em><em>Item</em><p>After</p></section>
```

### Nested tags repeated by times without do

Slim

```slim
section
  - 3.times
    em Item
  p After
```

HTML

```html
<section><em>Item</em><em>Item</em><em>Item</em><p>After</p></section>
```

### Following sibling after zero iterations with do

Slim

```slim
section
  - 0.times do
    em Item
  p After
```

HTML

```html
<section><p>After</p></section>
```

### Following sibling after zero iterations without do

Slim

```slim
section
  - 0.times
    em Item
  p After
```

HTML

```html
<section><p>After</p></section>
```
