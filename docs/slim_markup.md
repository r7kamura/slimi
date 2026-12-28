# Slim comments, doctypes and embedded engines

Run `bundle exec rspec spec/slim_markup_spec.rb` to check these examples. Each level-three heading starts an example. Local variables and options are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

A Slim comment `/` omits its nested body from HTML. An HTML comment `/!` keeps nested lines as comment text and consumes at most one space after `/!`. An IE conditional comment `/[...]` renders nested tags inside `<!--[...]>...<![endif]-->`. A sibling after any of these comments stays outside the comment.

`doctype` writes a declaration for the current `format`. The default format is `:xhtml`. `javascript:` and `css:` wrap the nested text in `script` or `style`. The colon may follow optional spaces, and the rest of the header line is the first body line, as in `javascript:alert(1)`. Attributes, including delimiter forms such as `javascript[type="module"]:`, are copied onto that tag. The body may start on the same line after that colon. Nested lines keep their relative indentation after the common indent is removed. `#{...}` is interpolated and HTML-escaped. `ruby:` inserts the nested Ruby into the generated template. `markdown:` needs a Tilt Markdown engine. `coffee:`, `sass:` and other engines that this parser does not treat as embedded blocks raise a parse error. `enable_engines`, `disable_engines` and `js_wrapper` change embedded output. An unknown doctype, a disabled engine, or Markdown interpolation is rejected instead of being omitted.

## Comments

### Extra space kept in an HTML comment

Slim

```slim
/!  Hello
```

HTML

```html
<!-- Hello-->
```

### Interpolated HTML comment

Slim

```slim
/! Hello #{name}
```

Local variables

```json
{"name":"<Ada>"}
```

HTML

```html
<!--Hello &lt;Ada&gt;-->
```

## Doctypes

### HTML5 doctype

Slim

```slim
doctype html
html
  body Hi
```

HTML

```html
<!DOCTYPE html><html><body>Hi</body></html>
```

### Strict doctype in the default XHTML format

Slim

```slim
doctype strict
```

HTML

```html
<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Strict//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-strict.dtd">
```

## Embedded engines

### Inline JavaScript after the colon

Slim

```slim
javascript:alert(1)
```

HTML

```html
<script>alert(1)</script>
```

### Space before the embedded colon

Slim

```slim
javascript :
  alert(1)
```

HTML

```html
<script>alert(1)</script>
```

### Nested JavaScript keeps relative indentation

Slim

```slim
javascript:
  if (a) {
    b
  }
```

HTML

```html
<script>if (a) {
  b
}</script>
```

### JavaScript interpolation is HTML-escaped

Slim

```slim
javascript:
  alert(#{name})
```

Local variables

```json
{"name":"<Ada>"}
```

HTML

```html
<script>alert(&lt;Ada&gt;)</script>
```

### JavaScript attributes including a delimiter form

Slim

```slim
javascript[type="module"]:
  foo
```

HTML

```html
<script type="module">foo</script>
```

### Inline JavaScript after delimited attributes

Slim

```slim
javascript[type="module"]:foo
```

HTML

```html
<script type="module">foo</script>
```

### CSS with a type attribute

Slim

```slim
css type="a":
  b
```

HTML

```html
<style type="a">b</style>
```

### CSS interpolation

Slim

```slim
css:
  body { color: #{color}; }
```

Local variables

```json
{"color":"red"}
```

HTML

```html
<style>body { color: red; }</style>
```

### Multi-line Ruby

Slim

```slim
ruby:
  a = 1
  b = 2
= b
```

HTML

```html
2
```
