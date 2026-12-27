# Slim syntax for analysis

Call `Slimi.parse(source)`. On success, walk `result.document.each_child` to
preserve sibling groups, or use
`result.document.each_descendant(type: Slimi::RubyNode)` in source order.
A control header excludes the indented body. Its children hold that body.
Locations use zero-based, exclusive-end character offsets in the original
string. Use `start_byte` and `end_byte` for byte slices. Ruby nodes show the
whole header or interpolation followed by the content slice below.

This experimental projection covers output, control headers and text
interpolation. It omits embedded Ruby blocks and does not fully model
attributes, whitespace or comments. It inherits the renderer's interpolation
grammar. It does not validate Ruby. A Slim syntax error returns a diagnostic
at the scanner position and no document. A leading BOM is still invalid.

## Branch siblings

```slim
- if true
  p 日本#{1+2}
/ comment
- else
  p= 3+4
```

```text
Document
  Control "- if true" "if true"
    Tag
      Text
        Interpolation "#{1+2}" "1+2"
  Comment
  Control "- else" "else"
    Tag
      Output "= 3+4" "3+4"
```

```html
<p>日本3</p>
```

## Escaped output

```slim
= "<"
```

```text
Document
  Output "= \"<\"" "\"<\""
```

```html
&lt;
```

## Unknown indicator

```slim
???
```

```diagnostic
UnknownLineIndicatorError 0...0
```

## Alternative branch

```slim
- if false
  = 1
- else
  p #{2}
```

```text
Document
  Control "- if false" "if false"
    Output "= 1" "1"
  Control "- else" "else"
    Tag
      Text
        Interpolation "#{2}" "2"
```

```html
<p>2</p>
```
