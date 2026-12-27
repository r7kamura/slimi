# Slim specification

Run `bundle exec rspec spec/slim_spec.rb` to check these examples. Each level-three heading starts an example. A horizontal rule separates examples under the same heading. Local variables and options are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

The current parser raises one exception. Parse errors give its class name within `Slimi::Errors`. Adjacent 👉👈 markers indicate its position and are removed before rendering. Lines start at one and character columns at zero.

Syntax trees and interpolation pairs describe the planned parser output. The tests do not yet compare them with a parsed document. Each pair gives the full interpolation and its Ruby content. Slim uses bare tag names where Haml uses a percent sign. Slim's `<>` adds spaces outside a tag.

## Elements

### Nested tags and inline text

Slim

```slim
section
  p Hello
```

Syntax tree

```text
Document
  Tag "section"
    Tag "p"
      Text "Hello"
```

HTML

```html
<section><p>Hello</p></section>
```

### Implicit div with an id and a class

Slim

```slim
#main.note Hi
```

HTML

```html
<div class="note" id="main">Hi</div>
```

### Preserving attribute order

Slim

```slim
p title="Hi" id="greeting" Hello
```

Options

```json
{"sort_attrs":false}
```

HTML

```html
<p title="Hi" id="greeting">Hello</p>
```

### Literal and Ruby attributes

Slim

```slim
a href=url title="Read" Go
```

Local variables

```json
{"url":"/?a&b"}
```

HTML

```html
<a href="/?a&amp;b" title="Read">Go</a>
```

### Interpolation after multibyte characters

Slim

```slim
p 日本#{name}
```

Local variables

```json
{"name":"<b>&"}
```

Syntax tree

```text
Document
  Tag "p"
    InterpolatedText "日本#{name}"
      Text "日本"
      Interpolation "#{name}"
```

Interpolations

```json
[["#{name}","name"]]
```

HTML

```html
<p>日本&lt;b&gt;&amp;</p>
```

### Escaped and raw output

Slim

```slim
p= name
p== name
```

Local variables

```json
{"name":"<b>Hi</b>"}
```

HTML

```html
<p>&lt;b&gt;Hi&lt;/b&gt;</p><p><b>Hi</b></p>
```

### Spaces around a link

Slim

```slim
p
  | Read
  a<> href=url here
  | today
```

Local variables

```json
{"url":"/"}
```

HTML

```html
<p>Read <a href="/">here</a> today</p>
```

### A Slim comment between branches

Slim

```slim
- if show
  p yes
/ comment
- else
  p no
```

Local variables

```json
{"show":false}
```

HTML

```html
<p>no</p>
```

---

Slim

```slim
- if show
  p yes
/ comment
- else
  p no
```

Local variables

```json
{"show":true}
```

HTML

```html
<p>yes</p>
```

## Syntax errors

### A Haml tag indicator

Slim

```slim
👉👈%p
```

Parse errors

```text
UnknownLineIndicatorError
```

### Missing attribute value

Slim

```slim
p title=👉👈
```

Parse errors

```text
InvalidEmptyAttributeError
```

### Inconsistent indentation

Slim

```slim
p
   b
  👉👈a
```

Parse errors

```text
MalformedIndentationError
```
