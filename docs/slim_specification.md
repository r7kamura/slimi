# Slim specification

Run `bundle exec rspec spec/slim_spec.rb` to check these examples. Each level-three heading starts an example. A horizontal rule separates examples under the same heading. Local variables and options are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

The renderer uses LegacyParser. Parse errors name its exception within `Slimi::Errors`. Diagnostic gives the single message expected from `Slimi.parse`. Both use the same position marked by 👉👈, removed before parsing. Lines start at one and character columns at zero. Legacy exceptions count columns from one, so the test subtracts one. Diagnostics must have zero width at the marker.

HTML is the expected language result. Most examples check it with the LegacyParser renderer. When Legacy rendering is present, that renderer must raise the named exception within `Slimi::Errors`. The HTML block still records the language result.

Each successful parse must match the entire Syntax tree. Two spaces indicate one level of nesting. Names omit the Slimi namespace and Node suffix. Tags show their name. Other children show their source slice as a JSON string.

Interpolations lists pairs in tree order. Each pair describes the full interpolation and its Ruby content as `[text, start, end]` with zero-based byte offsets into the Slim block and an exclusive end. Omitting this section means no interpolations.

Ruby ranges lists `[text, start, end]` for each Ruby expression and splat in tree order, using the same offsets. Omitting this section skips that check.

Slim uses bare tag names where Haml uses a percent sign. Slim's `<>` adds spaces outside a tag.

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

Syntax tree

```text
Document
  Tag "div"
    ShorthandAttribute "#main"
    ShorthandAttribute ".note"
    Text "Hi"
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

Syntax tree

```text
Document
  Tag "p"
    Attribute "title=\"Hi\""
      String "\"Hi\""
    Attribute "id=\"greeting\""
      String "\"greeting\""
    Text "Hello"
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

Syntax tree

```text
Document
  Tag "a"
    Attribute "href=url"
      RubyExpression "url"
    Attribute "title=\"Read\""
      String "\"Read\""
    Text "Go"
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
[[["#{name}",8,15],["name",10,14]]]
```

HTML

```html
<p>日本&lt;b&gt;&amp;</p>
```

### Repeated interpolation after multibyte characters

Slim

```slim
p 日本#{name}と#{name}
```

Local variables

```json
{"name":"A"}
```

Syntax tree

```text
Document
  Tag "p"
    InterpolatedText "日本#{name}と#{name}"
      Text "日本"
      Interpolation "#{name}"
      Text "と"
      Interpolation "#{name}"
```

Interpolations

```json
[
  [["#{name}",8,15],["name",10,14]],
  [["#{name}",18,25],["name",20,24]]
]
```

HTML

```html
<p>日本AとA</p>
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

Syntax tree

```text
Document
  Tag "p"
    Output "= name"
  Tag "p"
    Output "== name"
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

Syntax tree

```text
Document
  Tag "p"
    Text "| Read"
    Tag "a"
      Attribute "href=url"
        RubyExpression "url"
      Text "here"
    Text "| today"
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

Syntax tree

```text
Document
  Control "- if show"
    Tag "p"
      Text "yes"
  SlimComment "/ comment"
  Control "- else"
    Tag "p"
      Text "no"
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

Syntax tree

```text
Document
  Control "- if show"
    Tag "p"
      Text "yes"
  SlimComment "/ comment"
  Control "- else"
    Tag "p"
      Text "no"
```

HTML

```html
<p>yes</p>
```

## HTML attributes

### Ternary operation in an interpolated attribute

Slim

```slim
p id="#{(false ? 'notshown' : 'shown')}" = output_number
```

Local variables

```json
{"output_number":1337}
```

Syntax tree

```text
Document
  Tag "p"
    Attribute "id=\"#{(false ? 'notshown' : 'shown')}\""
      InterpolatedString "\"#{(false ? 'notshown' : 'shown')}\""
        Interpolation "#{(false ? 'notshown' : 'shown')}"
    Output "= output_number"
```

Interpolations

```json
[[["#{(false ? 'notshown' : 'shown')}",6,39],["(false ? 'notshown' : 'shown')",8,38]]]
```

HTML

```html
<p id="shown">1337</p>
```

### Ternary operation in a Ruby attribute

Slim

```slim
p id=(false ? 'notshown' : 'shown') = output_number
```

Local variables

```json
{"output_number":1337}
```

Syntax tree

```text
Document
  Tag "p"
    Attribute "id=(false ? 'notshown' : 'shown')"
      RubyExpression "(false ? 'notshown' : 'shown')"
    Output "= output_number"
```

Ruby ranges

```json
[["(false ? 'notshown' : 'shown')",5,35]]
```

HTML

```html
<p id="shown">1337</p>
```

### Class merging that skips a nil value

Slim

```slim
.alpha class="beta" class=nil class="gamma" Test it
```

Syntax tree

```text
Document
  Tag "div"
    ShorthandAttribute ".alpha"
    Attribute "class=\"beta\""
      String "\"beta\""
    Attribute "class=nil"
      RubyExpression "nil"
    Attribute "class=\"gamma\""
      String "\"gamma\""
    Text "Test it"
```

Ruby ranges

```json
[["nil",26,29]]
```

HTML

```html
<div class="alpha beta gamma">Test it</div>
```

### Class merging that skips an empty static class

Slim

```slim
.alpha class="beta" class="" class="gamma" Test it
```

Syntax tree

```text
Document
  Tag "div"
    ShorthandAttribute ".alpha"
    Attribute "class=\"beta\""
      String "\"beta\""
    Attribute "class=\"\""
      String "\"\""
    Attribute "class=\"gamma\""
      String "\"gamma\""
    Text "Test it"
```

HTML

```html
<div class="alpha beta gamma">Test it</div>
```

### Boolean attributes omitted for nil

Slim

```slim
- cond=nil
option selected=nil Text
option selected=cond Text2
```

Syntax tree

```text
Document
  Control "- cond=nil"
  Tag "option"
    Attribute "selected=nil"
      RubyExpression "nil"
    Text "Text"
  Tag "option"
    Attribute "selected=cond"
      RubyExpression "cond"
    Text "Text2"
```

Ruby ranges

```json
[["nil",27,30],["cond",52,56]]
```

HTML

```html
<option>Text</option><option>Text2</option>
```

### Boolean attribute kept as a string

Slim

```slim
option selected="selected" Text
```

Syntax tree

```text
Document
  Tag "option"
    Attribute "selected=\"selected\""
      String "\"selected\""
    Text "Text"
```

HTML

```html
<option selected="selected">Text</option>
```

### Class merging from arrays and comma-separated Ruby

Slim

```slim
.alpha class="beta" class=[[""], :gamma, nil, :delta, [true, false]]
.alpha class=:beta,:gamma
```

Syntax tree

```text
Document
  Tag "div"
    ShorthandAttribute ".alpha"
    Attribute "class=\"beta\""
      String "\"beta\""
    Attribute "class=[[\"\"], :gamma, nil, :delta, [true, false]]"
      RubyExpression "[[\"\"], :gamma, nil, :delta, [true, false]]"
  Tag "div"
    ShorthandAttribute ".alpha"
    Attribute "class=:beta,:gamma"
      RubyExpression ":beta,:gamma"
```

Ruby ranges

```json
[["[[\"\"], :gamma, nil, :delta, [true, false]]",26,68],[":beta,:gamma",82,94]]
```

HTML

```html
<div class="alpha beta gamma delta true false"></div><div class="alpha beta gamma"></div>
```

### Splat after an id shortcut

Slim

```slim
#myid*hash This is my title
```

Local variables

```json
{"hash":{"a":"The letter a","b":"The letter b"}}
```

Syntax tree

```text
Document
  Tag "div"
    ShorthandAttribute "#myid"
    Splat "*hash"
    Text "This is my title"
```

Ruby ranges

```json
[["hash",6,10]]
```

HTML

```html
<div a="The letter a" b="The letter b" id="myid">This is my title</div>
```

### Splat after a class shortcut

Slim

```slim
.myclass*hash This is my title
```

Local variables

```json
{"hash":{"a":"The letter a","b":"The letter b"}}
```

Syntax tree

```text
Document
  Tag "div"
    ShorthandAttribute ".myclass"
    Splat "*hash"
    Text "This is my title"
```

Ruby ranges

```json
[["hash",9,13]]
```

HTML

```html
<div a="The letter a" b="The letter b" class="myclass">This is my title</div>
```

### Splat after id and class shortcuts

Slim

```slim
#myid.myclass*hash This is my title
```

Local variables

```json
{"hash":{"a":"The letter a","b":"The letter b"}}
```

Syntax tree

```text
Document
  Tag "div"
    ShorthandAttribute "#myid"
    ShorthandAttribute ".myclass"
    Splat "*hash"
    Text "This is my title"
```

Ruby ranges

```json
[["hash",14,18]]
```

HTML

```html
<div a="The letter a" b="The letter b" class="myclass" id="myid">This is my title</div>
```

### Splat merging with a class shortcut

Slim

```slim
#myid.myclass *{class: [:secondclass, %w(x y z)]} *hash This is my title
```

Local variables

```json
{"hash":{"a":"The letter a","b":"The letter b"}}
```

Syntax tree

```text
Document
  Tag "div"
    ShorthandAttribute "#myid"
    ShorthandAttribute ".myclass"
    Splat "*{class: [:secondclass, %w(x y z)]}"
    Splat "*hash"
    Text "This is my title"
```

Ruby ranges

```json
[["{class: [:secondclass, %w(x y z)]}",15,49],["hash",51,55]]
```

HTML

```html
<div a="The letter a" b="The letter b" class="myclass secondclass x y z" id="myid">This is my title</div>
```

### Splat merging with arrays on an implicit div

Slim

```slim
*{a: 1, b: 2} *[[:c, 3], [:d, 4]] *[[:e, 5], [:f, 6]] This is my title
```

Syntax tree

```text
Document
  Tag "div"
    Splat "*{a: 1, b: 2}"
    Splat "*[[:c, 3], [:d, 4]]"
    Splat "*[[:e, 5], [:f, 6]]"
    Text "This is my title"
```

Ruby ranges

```json
[["{a: 1, b: 2}",1,13],["[[:c, 3], [:d, 4]]",15,33],["[[:e, 5], [:f, 6]]",35,53]]
```

HTML

```html
<div a="1" b="2" c="3" d="4" e="5" f="6">This is my title</div>
```

Legacy rendering

```text
UnknownLineIndicatorError
```

### Splat after a static attribute

Slim

```slim
h1 data-id="123" *hash This is my title
```

Local variables

```json
{"hash":{"a":"The letter a","b":"The letter b"}}
```

Syntax tree

```text
Document
  Tag "h1"
    Attribute "data-id=\"123\""
      String "\"123\""
    Splat "*hash"
    Text "This is my title"
```

Ruby ranges

```json
[["hash",18,22]]
```

HTML

```html
<h1 a="The letter a" b="The letter b" data-id="123">This is my title</h1>
```

### Class merging from true, false, and a splat

Slim

```slim
a class=true class=false
a class=false *{class:true}
a class=true
a class=false
```

Syntax tree

```text
Document
  Tag "a"
    Attribute "class=true"
      RubyExpression "true"
    Attribute "class=false"
      RubyExpression "false"
  Tag "a"
    Attribute "class=false"
      RubyExpression "false"
    Splat "*{class:true}"
  Tag "a"
    Attribute "class=true"
      RubyExpression "true"
  Tag "a"
    Attribute "class=false"
      RubyExpression "false"
```

Ruby ranges

```json
[["true",8,12],["false",19,24],["false",33,38],["{class:true}",40,52],["true",61,65],["false",74,79]]
```

HTML

```html
<a class="true false"></a><a class="false true"></a><a class="true"></a><a class="false"></a>
```

### Empty static name kept and empty class removed

Slim

```slim
p(id="marvin" name="" class="" data-info="Illudium Q-36")= output_number
```

Local variables

```json
{"output_number":1337}
```

Syntax tree

```text
Document
  Tag "p"
    Attribute "id=\"marvin\""
      String "\"marvin\""
    Attribute "name=\"\""
      String "\"\""
    Attribute "class=\"\""
      String "\"\""
    Attribute "data-info=\"Illudium Q-36\""
      String "\"Illudium Q-36\""
    Output "= output_number"
```

HTML

```html
<p data-info="Illudium Q-36" id="marvin" name="">1337</p>
```

### Empty dynamic class removed and empty Ruby string kept

Slim

```slim
p(id="marvin" class=nil nonempty=("".to_s) data-info="Illudium Q-36")= output_number
```

Local variables

```json
{"output_number":1337}
```

Syntax tree

```text
Document
  Tag "p"
    Attribute "id=\"marvin\""
      String "\"marvin\""
    Attribute "class=nil"
      RubyExpression "nil"
    Attribute "nonempty=(\"\".to_s)"
      RubyExpression "(\"\".to_s)"
    Attribute "data-info=\"Illudium Q-36\""
      String "\"Illudium Q-36\""
    Output "= output_number"
```

Ruby ranges

```json
[["nil",20,23],["(\"\".to_s)",33,42]]
```

HTML

```html
<p data-info="Illudium Q-36" id="marvin" nonempty="">1337</p>
```

### Boolean and valued attributes with unusual names

Slim

```slim
p
  img(src='img.png' whatsthis?!)
  img src='img.png' whatsthis?!="wtf"
```

Syntax tree

```text
Document
  Tag "p"
    Tag "img"
      Attribute "src='img.png'"
        String "'img.png'"
      Attribute "whatsthis?!"
    Tag "img"
      Attribute "src='img.png'"
        String "'img.png'"
      Attribute "whatsthis?!=\"wtf\""
        String "\"wtf\""
```

HTML

```html
<p><img src="img.png" whatsthis?!="" /><img src="img.png" whatsthis?!="wtf" /></p>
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

Diagnostic

```text
Unknown line indicator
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

Diagnostic

```text
Expected Ruby expression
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

Diagnostic

```text
Inconsistent indentation
```

### Missing value after multibyte characters

Slim

```slim
section
  p title="日本" id=👉👈
```

Parse errors

```text
InvalidEmptyAttributeError
```

Diagnostic

```text
Expected Ruby expression
```
