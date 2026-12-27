# Slim comments

Run `bundle exec rspec spec/slim_comments_spec.rb` to check these examples. Each level-three heading starts an example. Local variables are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

A Slim comment `/` omits its nested body from HTML. An HTML comment `/!` keeps nested lines as comment text. An IE conditional comment `/[...]` renders nested tags inside `<!--[...]>...<![endif]-->`. A sibling after any of these comments stays outside the comment.

## Comments

### Nested tag omitted by a Slim comment

Slim

```slim
h1 Title
/ skip this
  em Hidden
aside After
```

HTML

```html
<h1>Title</h1><aside>After</aside>
```

### Nested line kept as HTML comment text

Slim

```slim
h1 Title
/! Keep this
  em Hidden
aside After
```

HTML

```html
<h1>Title</h1><!--Keep this
em Hidden--><aside>After</aside>
```

### Nested tag kept inside an IE conditional comment

Slim

```slim
/[ if IE ]
  strong Old
p After
```

HTML

```html
<!--[if IE]><strong>Old</strong><![endif]--><p>After</p>
```
