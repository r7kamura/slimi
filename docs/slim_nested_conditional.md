# Slim nested conditional

Run `bundle exec rspec spec/nested_conditional_spec.rb` to check these examples. Each level-three heading starts an example. Local variables are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

An `if`/`else` nested in a tag renders only the selected child. Both branches have content. A sibling after the branch stays after the selected child. Parent attributes stay on the parent. These examples are distinct from a Slim comment between branches and from an empty branch.

## Nested conditionals

### Original tag with if and else

Slim

```slim
h3.subtitle
  - if true
    a href="#" Title true
  - else
    a href="#" Title false
```

HTML

```html
<h3 class="subtitle"><a href="#">Title true</a></h3>
```

### Account link selected when the local is true

Slim

```slim
nav.menu id="site"
  - if signed_in
    a href="/account" Account
  - else
    a href="/login" Login
  span After
footer Next
```

Local variables

```json
{"signed_in":true}
```

HTML

```html
<nav class="menu" id="site"><a href="/account">Account</a><span>After</span></nav><footer>Next</footer>
```

### Archive link selected when the local is false

Slim

```slim
article.card data-id="42"
  h2 Title
  - if featured
    a href="/featured" Featured
  - else
    a href="/archive" Archive
  p After
```

Local variables

```json
{"featured":false}
```

HTML

```html
<article class="card" data-id="42"><h2>Title</h2><a href="/archive">Archive</a><p>After</p></article>
```
