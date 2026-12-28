# Slim specification

This specification describes how Slimi parses and renders Slim templates. See the [Slim guide](slim_guide.md) for a walkthrough.

Each example shows the Slim source, its syntax tree and the rendered HTML. Two spaces in the tree mark one level of nesting. In syntax errors, 👉👈 marks the position where parsing fails. The [test suite](https://github.com/r7kamura/slimi/blob/11ab39a212320fd64402686da27e4f265bd33b3f/spec/slim_spec.rb) checks the examples, including whitespace and [source ranges](#reading-the-examples).

## Elements

### Nesting and inline text

Indent a line to make it a child of the preceding tag. Text after a tag name becomes a text node.

#### Nested tags and inline text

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

### ID and class shortcuts

An omitted tag name defaults to `div`.

#### Implicit div with an id and a class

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

### Doctypes

`doctype` writes a declaration for the current output format. The default is `:xhtml`.

#### HTML5 doctype

Slim

```slim
doctype html
html
  body Hi
```

Syntax tree

```text
Document
  Doctype "doctype html"
  Tag "html"
    Tag "body"
      Text "Hi"
```

HTML

```html
<!DOCTYPE html><html><body>Hi</body></html>
```

#### Strict doctype in the default XHTML format

Slim

```slim
doctype strict
```

Syntax tree

```text
Document
  Doctype "doctype strict"
```

HTML

```html
<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Strict//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-strict.dtd">
```

## Text and comments

### Text lines and interpolation

#### Quoted interpolation on the same line as the pipe

Slim

```slim
p
  | Track "#{2 + 3}"
```

Syntax tree

```text
Document
  Tag "p"
    InterpolatedText "| Track \"#{2 + 3}\""
      Text "Track \""
      Interpolation "#{2 + 3}"
      Text "\""
```

Interpolations

```json
[[["#{2 + 3}",13,21],["2 + 3",15,20]]]
```

HTML

```html
<p>Track "5"</p>
```

#### Quoted interpolation on the line after the pipe

Slim

```slim
p
  |
    Track "#{2 + 3}"
```

Syntax tree

```text
Document
  Tag "p"
    InterpolatedText "|\n    Track \"#{2 + 3}\""
      Text "\n    Track \""
      Interpolation "#{2 + 3}"
      Text "\""
```

Interpolations

```json
[[["#{2 + 3}",17,25],["2 + 3",19,24]]]
```

HTML

```html
<p>Track "5"</p>
```

#### Escaped interpolation at the start of tag text

Slim

```slim
p #{2 + 3} tracks
p \#{2 + 3} tracks
```

Syntax tree

```text
Document
  Tag "p"
    InterpolatedText "#{2 + 3} tracks"
      Interpolation "#{2 + 3}"
      Text " tracks"
  Tag "p"
    Text "\\#{2 + 3} tracks"
```

Interpolations

```json
[[["#{2 + 3}",2,10],["2 + 3",4,9]]]
```

HTML

```html
<p>5 tracks</p><p>#{2 + 3} tracks</p>
```

#### Escaped interpolation in the middle of tag text

Slim

```slim
p Play #{2 + 3} tracks
p Play \#{2 + 3} tracks
```

Syntax tree

```text
Document
  Tag "p"
    InterpolatedText "Play #{2 + 3} tracks"
      Text "Play "
      Interpolation "#{2 + 3}"
      Text " tracks"
  Tag "p"
    Text "Play \\#{2 + 3} tracks"
```

Interpolations

```json
[[["#{2 + 3}",7,15],["2 + 3",9,14]]]
```

HTML

```html
<p>Play 5 tracks</p><p>Play #{2 + 3} tracks</p>
```

### Interpolation boundaries

Offsets count bytes from the start of the template. Repeated expressions have distinct ranges even when their text matches.

#### Interpolation after multibyte characters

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

#### Repeated interpolation after multibyte characters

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

### Comments

A Slim comment `/` omits its nested body from HTML. An HTML comment `/!` keeps nested lines as comment text and consumes at most one space after `/!`. An IE conditional comment `/[...]` renders nested tags inside `<!--[...]>...<![endif]-->`. A sibling after any of these comments stays outside the comment.

#### Nested tag omitted by a Slim comment

Slim

```slim
h1 Title
/ skip this
  em Hidden
aside After
```

Syntax tree

```text
Document
  Tag "h1"
    Text "Title"
  SlimComment "/ skip this\n  em Hidden"
  Tag "aside"
    Text "After"
```

HTML

```html
<h1>Title</h1><aside>After</aside>
```

#### Nested line kept as HTML comment text

Slim

```slim
h1 Title
/! Keep this
  em Hidden
aside After
```

Syntax tree

```text
Document
  Tag "h1"
    Text "Title"
  HtmlComment "/! "
    Text "Keep this\n  em Hidden"
  Tag "aside"
    Text "After"
```

HTML

```html
<h1>Title</h1><!--Keep this
em Hidden--><aside>After</aside>
```

#### Nested tag kept inside an IE conditional comment

Slim

```slim
/[ if IE ]
  strong Old
p After
```

Syntax tree

```text
Document
  HtmlComment "/[ if IE ]"
    Tag "strong"
      Text "Old"
  Tag "p"
    Text "After"
```

HTML

```html
<!--[if IE]><strong>Old</strong><![endif]--><p>After</p>
```

#### Extra space kept in an HTML comment

Slim

```slim
/!  Hello
```

Syntax tree

```text
Document
  HtmlComment "/! "
    Text " Hello"
```

HTML

```html
<!-- Hello-->
```

#### Interpolated HTML comment

Slim

```slim
/! Hello #{name}
```

Local variables

```json
{"name":"<Ada>"}
```

Syntax tree

```text
Document
  HtmlComment "/! "
    InterpolatedText "Hello #{name}"
      Text "Hello "
      Interpolation "#{name}"
```

Interpolations

```json
[[["#{name}",9,16],["name",11,15]]]
```

HTML

```html
<!--Hello &lt;Ada&gt;-->
```

## Attributes

### Order and values

#### Preserving attribute order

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

#### Literal and Ruby attributes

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

#### Boolean attributes omitted for nil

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

#### Boolean attribute kept as a string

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

#### Empty static name kept and empty class removed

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

#### Empty dynamic class removed and empty Ruby string kept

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

#### Boolean and valued attributes with unusual names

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

### Interpolation and escaping

The attribute operator controls the literal text. With `=`, a literal ampersand becomes `&amp;`. With `==`, the literal `&amp;` stays intact. In both cases, `#{...}` escapes the interpolated value once and `#{{...}}` inserts it verbatim. The last example deliberately produces invalid HTML to show the raw quote.

#### Nested Ruby quotes and interpolation inside a quoted attribute

Slim

```slim
span title="Page #{"#{2 + 3}" + " of 8"}!"
```

Syntax tree

```text
Document
  Tag "span"
    Attribute "title=\"Page #{\"#{2 + 3}\" + \" of 8\"}!\""
      InterpolatedString "\"Page #{\"#{2 + 3}\" + \" of 8\"}!\""
        Text "Page "
        Interpolation "#{\"#{2 + 3}\" + \" of 8\"}"
        Text "!"
```

Interpolations

```json
[[["#{\"#{2 + 3}\" + \" of 8\"}",17,40],["\"#{2 + 3}\" + \" of 8\"",19,39]]]
```

HTML

```html
<span title="Page 5 of 8!"></span>
```

#### Escaped interpolation with either attribute operator

Slim

```slim
span title="A&#{'"<&>'}" data-label=="A&amp;#{'"<&>'}"
```

Syntax tree

```text
Document
  Tag "span"
    Attribute "title=\"A&#{'\"<&>'}\""
      InterpolatedString "\"A&#{'\"<&>'}\""
        Text "A&"
        Interpolation "#{'\"<&>'}"
    Attribute "data-label==\"A&amp;#{'\"<&>'}\""
      InterpolatedString "\"A&amp;#{'\"<&>'}\""
        Text "A&amp;"
        Interpolation "#{'\"<&>'}"
```

Interpolations

```json
[[["#{'\"<&>'}",14,23],["'\"<&>'",16,22]],[["#{'\"<&>'}",44,53],["'\"<&>'",46,52]]]
```

HTML

```html
<span data-label="A&amp;&quot;&lt;&amp;&gt;" title="A&amp;&quot;&lt;&amp;&gt;"></span>
```

#### Raw interpolation with either attribute operator

Slim

```slim
span title="A&#{{'"<&>'}}" data-label=="A&amp;#{{'"<&>'}}"
```

Syntax tree

```text
Document
  Tag "span"
    Attribute "title=\"A&#{{'\"<&>'}}\""
      InterpolatedString "\"A&#{{'\"<&>'}}\""
        Text "A&"
        Interpolation "#{{'\"<&>'}}"
    Attribute "data-label==\"A&amp;#{{'\"<&>'}}\""
      InterpolatedString "\"A&amp;#{{'\"<&>'}}\""
        Text "A&amp;"
        Interpolation "#{{'\"<&>'}}"
```

Interpolations

```json
[[["#{{'\"<&>'}}",14,25],["'\"<&>'",17,23]],[["#{{'\"<&>'}}",46,57],["'\"<&>'",49,55]]]
```

HTML

```html
<span data-label="A&amp;"<&>" title="A&amp;"<&>"></span>
```

### Conditional values

#### Ternary operation in an interpolated attribute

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

#### Ternary operation in a Ruby attribute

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

### Class merging

#### Class merging that skips a nil value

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

#### Class merging that skips an empty static class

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

#### Class merging from arrays and comma-separated Ruby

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

### Splats

A splat expands a Ruby collection into attributes. The Ruby range excludes the leading `*`.

#### Splat after an id shortcut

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

#### Splat after a class shortcut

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

#### Splat after id and class shortcuts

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

#### Splat merging with a class shortcut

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

#### Splat merging with arrays on an implicit div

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

#### Splat after a static attribute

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

#### Class merging from true, false, and a splat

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

## Ruby output

### Escaped and raw output

Use `=` to escape HTML and `==` to insert the result verbatim. Newlines in Ruby strings survive escaping.

#### Escaped and raw output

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

#### Double quotes after a newline

Slim

```slim
pre = "Status:\n<em>\"Ready\"</em>"
```

Syntax tree

```text
Document
  Tag "pre"
    Output "= \"Status:\\n<em>\\\"Ready\\\"</em>\""
```

HTML

```html
<pre>Status:
&lt;em&gt;&quot;Ready&quot;&lt;/em&gt;</pre>
```

#### Single quotes around a multiline string

Slim

```slim
p = "'<b>First</b>\nLast'"
```

Syntax tree

```text
Document
  Tag "p"
    Output "= \"'<b>First</b>\\nLast'\""
```

HTML

```html
<p>&#39;&lt;b&gt;First&lt;/b&gt;
Last&#39;</p>
```

### Method calls

The [example scope](https://github.com/r7kamura/slimi/blob/11ab39a212320fd64402686da27e4f265bd33b3f/spec/slim_spec.rb) defines the helpers used here. A postfix `if` can suppress the call while leaving the surrounding tag in place.

#### Calling hello_world with no arguments

Slim

```slim
p
  = hello_world
```

Syntax tree

```text
Document
  Tag "p"
    Output "= hello_world"
```

HTML

```html
<p>Hello World from @env</p>
```

#### Calling hello_world after a true postfix if

Slim

```slim
p
  = hello_world if true
```

Syntax tree

```text
Document
  Tag "p"
    Output "= hello_world if true"
```

HTML

```html
<p>Hello World from @env</p>
```

#### Calling hello_world with parentheses

Slim

```slim
p
  = hello_world("Hello Ruby!")
```

Syntax tree

```text
Document
  Tag "p"
    Output "= hello_world(\"Hello Ruby!\")"
```

HTML

```html
<p>Hello Ruby!</p>
```

#### Calling hello_world without parentheses

Slim

```slim
p
  = hello_world "Hello Ruby!"
```

Syntax tree

```text
Document
  Tag "p"
    Output "= hello_world \"Hello Ruby!\""
```

HTML

```html
<p>Hello Ruby!</p>
```

#### Calling hello_world with a keyword argument

Slim

```slim
p
  = hello_world "Hello Ruby!", dummy: "value"
```

Syntax tree

```text
Document
  Tag "p"
    Output "= hello_world \"Hello Ruby!\", dummy: \"value\""
```

HTML

```html
<p>Hello Ruby!dummy value</p>
```

#### Call with no arguments

Slim

```slim
p
  = shout
```

Syntax tree

```text
Document
  Tag "p"
    Output "= shout"
```

HTML

```html
<p>Hello</p>
```

#### True postfix if keeps the call

Slim

```slim
p
  = shout if visible
```

Local variables

```json
{"visible":true}
```

Syntax tree

```text
Document
  Tag "p"
    Output "= shout if visible"
```

HTML

```html
<p>Hello</p>
```

#### False postfix if skips the call and keeps the tag

Slim

```slim
p
  = shout if visible
```

Local variables

```json
{"visible":false}
```

Syntax tree

```text
Document
  Tag "p"
    Output "= shout if visible"
```

HTML

```html
<p></p>
```

#### Call with parentheses

Slim

```slim
p
  = shout("Hi")
```

Syntax tree

```text
Document
  Tag "p"
    Output "= shout(\"Hi\")"
```

HTML

```html
<p>Hi</p>
```

#### Call without parentheses

Slim

```slim
p
  = shout "Hi"
```

Syntax tree

```text
Document
  Tag "p"
    Output "= shout \"Hi\""
```

HTML

```html
<p>Hi</p>
```

#### Call with a keyword argument and no parentheses

Slim

```slim
p
  = shout "Hi", extra: "!"
```

Syntax tree

```text
Document
  Tag "p"
    Output "= shout \"Hi\", extra: \"!\""
```

HTML

```html
<p>Hiextra !</p>
```

#### Call with a keyword argument and parentheses

Slim

```slim
p
  = shout("Hi", extra: "!")
```

Syntax tree

```text
Document
  Tag "p"
    Output "= shout(\"Hi\", extra: \"!\")"
```

HTML

```html
<p>Hiextra !</p>
```

### Identifiers ending in do

The letters `do` at the end of a Ruby identifier do not open a block.

#### Variable ending in do

Slim

```slim
- appelido=10
p= appelido
- appelido
```

Syntax tree

```text
Document
  Control "- appelido=10"
  Tag "p"
    Output "= appelido"
  Control "- appelido"
```

HTML

```html
<p>10</p>
```

#### Assignment and output of a variable ending in do

Slim

```slim
- credo = 10
p= credo
aside After
```

Syntax tree

```text
Document
  Control "- credo = 10"
  Tag "p"
    Output "= credo"
  Tag "aside"
    Text "After"
```

HTML

```html
<p>10</p><aside>After</aside>
```

#### Non-output reference of a variable ending in do

Slim

```slim
- lido = "kept"
- lido
p After
```

Syntax tree

```text
Document
  Control "- lido = \"kept\""
  Control "- lido"
  Tag "p"
    Text "After"
```

HTML

```html
<p>After</p>
```

#### Assignment, output, and non-output reference before following siblings

Slim

```slim
section
  - todo = 7
  p= todo
  - todo
  span After
footer Next
```

Syntax tree

```text
Document
  Tag "section"
    Control "- todo = 7"
    Tag "p"
      Output "= todo"
    Control "- todo"
    Tag "span"
      Text "After"
  Tag "footer"
    Text "Next"
```

HTML

```html
<section><p>7</p><span>After</span></section><footer>Next</footer>
```

## Control flow

### Branches inside tags

Only the selected branch renders. Siblings after the branch render in either case.

#### Tag with if and else

Slim

```slim
h3.subtitle
  - if true
    a href="#" Title true
  - else
    a href="#" Title false
```

Syntax tree

```text
Document
  Tag "h3"
    ShorthandAttribute ".subtitle"
    Control "- if true"
      Tag "a"
        Attribute "href=\"#\""
          String "\"#\""
        Text "Title true"
    Control "- else"
      Tag "a"
        Attribute "href=\"#\""
          String "\"#\""
        Text "Title false"
```

HTML

```html
<h3 class="subtitle"><a href="#">Title true</a></h3>
```

#### Else branch with a false condition

Slim

```slim
h3.subtitle
  - if false
    a href="#" Title true
  - else
    a href="#" Title false
```

Syntax tree

```text
Document
  Tag "h3"
    ShorthandAttribute ".subtitle"
    Control "- if false"
      Tag "a"
        Attribute "href=\"#\""
          String "\"#\""
        Text "Title true"
    Control "- else"
      Tag "a"
        Attribute "href=\"#\""
          String "\"#\""
        Text "Title false"
```

HTML

```html
<h3 class="subtitle"><a href="#">Title false</a></h3>
```

#### Account link selected when the local is true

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

Syntax tree

```text
Document
  Tag "nav"
    ShorthandAttribute ".menu"
    Attribute "id=\"site\""
      String "\"site\""
    Control "- if signed_in"
      Tag "a"
        Attribute "href=\"/account\""
          String "\"/account\""
        Text "Account"
    Control "- else"
      Tag "a"
        Attribute "href=\"/login\""
          String "\"/login\""
        Text "Login"
    Tag "span"
      Text "After"
  Tag "footer"
    Text "Next"
```

HTML

```html
<nav class="menu" id="site"><a href="/account">Account</a><span>After</span></nav><footer>Next</footer>
```

#### Login link selected when signed out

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
{"signed_in":false}
```

Syntax tree

```text
Document
  Tag "nav"
    ShorthandAttribute ".menu"
    Attribute "id=\"site\""
      String "\"site\""
    Control "- if signed_in"
      Tag "a"
        Attribute "href=\"/account\""
          String "\"/account\""
        Text "Account"
    Control "- else"
      Tag "a"
        Attribute "href=\"/login\""
          String "\"/login\""
        Text "Login"
    Tag "span"
      Text "After"
  Tag "footer"
    Text "Next"
```

HTML

```html
<nav class="menu" id="site"><a href="/login">Login</a><span>After</span></nav><footer>Next</footer>
```

#### Archive link selected when the local is false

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

Syntax tree

```text
Document
  Tag "article"
    ShorthandAttribute ".card"
    Attribute "data-id=\"42\""
      String "\"42\""
    Tag "h2"
      Text "Title"
    Control "- if featured"
      Tag "a"
        Attribute "href=\"/featured\""
          String "\"/featured\""
        Text "Featured"
    Control "- else"
      Tag "a"
        Attribute "href=\"/archive\""
          String "\"/archive\""
        Text "Archive"
    Tag "p"
      Text "After"
```

HTML

```html
<article class="card" data-id="42"><h2>Title</h2><a href="/archive">Archive</a><p>After</p></article>
```

#### Featured link selected when the local is true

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
{"featured":true}
```

Syntax tree

```text
Document
  Tag "article"
    ShorthandAttribute ".card"
    Attribute "data-id=\"42\""
      String "\"42\""
    Tag "h2"
      Text "Title"
    Control "- if featured"
      Tag "a"
        Attribute "href=\"/featured\""
          String "\"/featured\""
        Text "Featured"
    Control "- else"
      Tag "a"
        Attribute "href=\"/archive\""
          String "\"/archive\""
        Text "Archive"
    Tag "p"
      Text "After"
```

HTML

```html
<article class="card" data-id="42"><h2>Title</h2><a href="/featured">Featured</a><p>After</p></article>
```

### Comments between branches

#### A Slim comment between branches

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

### Consecutive conditions

Each condition controls its own children. When both conditions hold, the bodies render in source order.

#### Consecutive conditionals

Slim

```slim
div
  - if show_first? true
      p The first paragraph
  - if show_first? true
      p The second paragraph
```

Syntax tree

```text
Document
  Tag "div"
    Control "- if show_first? true"
      Tag "p"
        Text "The first paragraph"
    Control "- if show_first? true"
      Tag "p"
        Text "The second paragraph"
```

HTML

```html
<div><p>The first paragraph</p><p>The second paragraph</p></div>
```

#### Both local conditions true keep both paragraphs and the following siblings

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

Syntax tree

```text
Document
  Tag "div"
    Control "- if show_first"
      Tag "p"
        Text "The first paragraph"
    Control "- if show_second"
      Tag "p"
        Text "The second paragraph"
    Tag "span"
      Text "After"
  Tag "footer"
    Text "Next"
```

HTML

```html
<div><p>The first paragraph</p><p>The second paragraph</p><span>After</span></div><footer>Next</footer>
```

#### First true and second false keep the first paragraph and the following siblings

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

Syntax tree

```text
Document
  Tag "div"
    Control "- if show_first"
      Tag "p"
        Text "The first paragraph"
    Control "- if show_second"
      Tag "p"
        Text "The second paragraph"
    Tag "span"
      Text "After"
  Tag "footer"
    Text "Next"
```

HTML

```html
<div><p>The first paragraph</p><span>After</span></div><footer>Next</footer>
```

#### First false and second true keep the second paragraph and the following siblings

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

Syntax tree

```text
Document
  Tag "div"
    Control "- if show_first"
      Tag "p"
        Text "The first paragraph"
    Control "- if show_second"
      Tag "p"
        Text "The second paragraph"
    Tag "span"
      Text "After"
  Tag "footer"
    Text "Next"
```

HTML

```html
<div><p>The second paragraph</p><span>After</span></div><footer>Next</footer>
```

#### Both local conditions false keep only the following siblings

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

Syntax tree

```text
Document
  Tag "div"
    Control "- if show_first"
      Tag "p"
        Text "The first paragraph"
    Control "- if show_second"
      Tag "p"
        Text "The second paragraph"
    Tag "span"
      Text "After"
  Tag "footer"
    Text "Next"
```

HTML

```html
<div><span>After</span></div><footer>Next</footer>
```

### Strings containing when

The string `'when'` inside an `unless` condition does not start a branch. Extra spaces after the text pipe carry through to the output.

#### Unless with a when string in the condition

Slim

```slim
- if true
  | Hello

- unless 'when' == nil
  |  world
```

Syntax tree

```text
Document
  Control "- if true"
    Text "| Hello"
  Control "- unless 'when' == nil"
    Text "|  world"
```

HTML

```html
Hello world
```

#### True unless keeps the spaced body after the first if

Slim

```slim
- if show_first
  | Hello

- unless 'when' == missing
  |  world
footer Next
```

Local variables

```json
{"show_first":true,"missing":null}
```

Syntax tree

```text
Document
  Control "- if show_first"
    Text "| Hello"
  Control "- unless 'when' == missing"
    Text "|  world"
  Tag "footer"
    Text "Next"
```

HTML

```html
Hello world<footer>Next</footer>
```

#### False unless skips the spaced body after the first if

Slim

```slim
- if show_first
  | Hello

- unless 'when' == 'when'
  |  world
footer Next
```

Local variables

```json
{"show_first":true}
```

Syntax tree

```text
Document
  Control "- if show_first"
    Text "| Hello"
  Control "- unless 'when' == 'when'"
    Text "|  world"
  Tag "footer"
    Text "Next"
```

HTML

```html
Hello<footer>Next</footer>
```

#### False first if keeps the leading space of the following body

Slim

```slim
- if show_first
  | Hello

- unless 'when' == missing
  |  world
footer Next
```

Local variables

```json
{"show_first":false,"missing":null}
```

Syntax tree

```text
Document
  Control "- if show_first"
    Text "| Hello"
  Control "- unless 'when' == missing"
    Text "|  world"
  Tag "footer"
    Text "Next"
```

HTML

```html
 world<footer>Next</footer>
```

#### Body without an extra space joins Hello and world

Slim

```slim
- if true
  | Hello

- unless 'when' == nil
  | world
```

Syntax tree

```text
Document
  Control "- if true"
    Text "| Hello"
  Control "- unless 'when' == nil"
    Text "| world"
```

HTML

```html
Helloworld
```

### Loops

A control line such as `- 3.times` repeats the nested body. The `do` keyword is optional. A sibling after the loop stays outside the repeated body, including when the loop runs zero times.

#### Nested tags repeated by times with do

Slim

```slim
section
  - 3.times do
    em Item
  p After
```

Syntax tree

```text
Document
  Tag "section"
    Control "- 3.times do"
      Tag "em"
        Text "Item"
    Tag "p"
      Text "After"
```

HTML

```html
<section><em>Item</em><em>Item</em><em>Item</em><p>After</p></section>
```

#### Nested tags repeated by times without do

Slim

```slim
section
  - 3.times
    em Item
  p After
```

Syntax tree

```text
Document
  Tag "section"
    Control "- 3.times"
      Tag "em"
        Text "Item"
    Tag "p"
      Text "After"
```

HTML

```html
<section><em>Item</em><em>Item</em><em>Item</em><p>After</p></section>
```

#### Following sibling after zero iterations with do

Slim

```slim
section
  - 0.times do
    em Item
  p After
```

Syntax tree

```text
Document
  Tag "section"
    Control "- 0.times do"
      Tag "em"
        Text "Item"
    Tag "p"
      Text "After"
```

HTML

```html
<section><p>After</p></section>
```

#### Following sibling after zero iterations without do

Slim

```slim
section
  - 0.times
    em Item
  p After
```

Syntax tree

```text
Document
  Tag "section"
    Control "- 0.times"
      Tag "em"
        Text "Item"
    Tag "p"
      Text "After"
```

HTML

```html
<section><p>After</p></section>
```

### Empty branches

An `if` or `unless` with no nested body renders nothing. An `if` whose only nested line is a Slim comment also renders nothing. A sibling after any of these branches stays in the HTML. The same branch without that sibling renders the empty string.

#### Empty if before a following sibling

Slim

```slim
- if visible
aside After
```

Local variables

```json
{"visible":true}
```

Syntax tree

```text
Document
  Control "- if visible"
  Tag "aside"
    Text "After"
```

HTML

```html
<aside>After</aside>
```

#### Empty if without a sibling

Slim

```slim
- if visible
```

Local variables

```json
{"visible":true}
```

Syntax tree

```text
Document
  Control "- if visible"
```

HTML

```html

```

#### Empty unless before a following sibling

Slim

```slim
- unless hidden
aside After
```

Local variables

```json
{"hidden":true}
```

Syntax tree

```text
Document
  Control "- unless hidden"
  Tag "aside"
    Text "After"
```

HTML

```html
<aside>After</aside>
```

#### Empty unless without a sibling

Slim

```slim
- unless hidden
```

Local variables

```json
{"hidden":true}
```

Syntax tree

```text
Document
  Control "- unless hidden"
```

HTML

```html

```

#### Comment-only if before a following sibling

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

Syntax tree

```text
Document
  Control "- if visible"
    SlimComment "/ skip this"
  Tag "aside"
    Text "After"
```

HTML

```html
<aside>After</aside>
```

#### Comment-only if without a sibling

Slim

```slim
- if visible
  / skip this
```

Local variables

```json
{"visible":true}
```

Syntax tree

```text
Document
  Control "- if visible"
    SlimComment "/ skip this"
```

HTML

```html

```

### Empty output branches

An output `if` with no nested body renders nothing. An output `if` whose only nested line is a Slim comment also renders nothing. A sibling after either of these lines stays in the HTML. The same output `if` without that sibling renders the empty string.

#### Empty output if before a following sibling

Slim

```slim
= if ready
footer Next
```

Local variables

```json
{"ready":true}
```

Syntax tree

```text
Document
  Output "= if ready"
  Tag "footer"
    Text "Next"
```

HTML

```html
<footer>Next</footer>
```

#### Empty output if without a sibling

Slim

```slim
= if ready
```

Local variables

```json
{"ready":true}
```

Syntax tree

```text
Document
  Output "= if ready"
```

HTML

```html

```

#### Comment-only output if before a following sibling

Slim

```slim
= if ready
  / omitted
footer Next
```

Local variables

```json
{"ready":true}
```

Syntax tree

```text
Document
  Output "= if ready"
    SlimComment "/ omitted"
  Tag "footer"
    Text "Next"
```

HTML

```html
<footer>Next</footer>
```

#### Comment-only output if without a sibling

Slim

```slim
= if ready
  / omitted
```

Local variables

```json
{"ready":true}
```

Syntax tree

```text
Document
  Output "= if ready"
    SlimComment "/ omitted"
```

HTML

```html

```

## Whitespace

### Spaces around tags

The `<>` modifier adds a space on each side of a tag.

#### Spaces around a link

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

### Trailing spaces after output

`=>` and `==>` append one trailing space after the output. `=` and `==` do not. A following `!` makes that space visible. Nested output keeps the space inside the parent tag. Output written immediately after a tag puts the space after the closing tag.

#### Nested escaped output with a trailing space

Slim

```slim
section
  => greeting
  | !
```

Local variables

```json
{"greeting":"Hi & bye"}
```

Syntax tree

```text
Document
  Tag "section"
    Output "=> greeting"
    Text "| !"
```

HTML

```html
<section>Hi &amp; bye !</section>
```

#### Nested escaped output without a trailing space

Slim

```slim
section
  = greeting
  |!
```

Local variables

```json
{"greeting":"Hi & bye"}
```

Syntax tree

```text
Document
  Tag "section"
    Output "= greeting"
    Text "|!"
```

HTML

```html
<section>Hi &amp; bye!</section>
```

#### Escaped output with a trailing space after a tag

Slim

```slim
aside=> greeting
| !
```

Local variables

```json
{"greeting":"Hi & bye"}
```

Syntax tree

```text
Document
  Tag "aside"
    Output "=> greeting"
  Text "| !"
```

HTML

```html
<aside>Hi &amp; bye</aside> !
```

#### Escaped output without a trailing space after a tag

Slim

```slim
aside= greeting
|!
```

Local variables

```json
{"greeting":"Hi & bye"}
```

Syntax tree

```text
Document
  Tag "aside"
    Output "= greeting"
  Text "|!"
```

HTML

```html
<aside>Hi &amp; bye</aside>!
```

#### Nested raw output with a trailing space

Slim

```slim
section
  ==> snippet
  | !
```

Local variables

```json
{"snippet":"<i>Hi</i>"}
```

Syntax tree

```text
Document
  Tag "section"
    Output "==> snippet"
    Text "| !"
```

HTML

```html
<section><i>Hi</i> !</section>
```

#### Nested raw output without a trailing space

Slim

```slim
section
  == snippet
  |!
```

Local variables

```json
{"snippet":"<i>Hi</i>"}
```

Syntax tree

```text
Document
  Tag "section"
    Output "== snippet"
    Text "|!"
```

HTML

```html
<section><i>Hi</i>!</section>
```

#### Raw output with a trailing space after a tag

Slim

```slim
aside==> snippet
| !
```

Local variables

```json
{"snippet":"<i>Hi</i>"}
```

Syntax tree

```text
Document
  Tag "aside"
    Output "==> snippet"
  Text "| !"
```

HTML

```html
<aside><i>Hi</i></aside> !
```

#### Raw output without a trailing space after a tag

Slim

```slim
aside== snippet
|!
```

Local variables

```json
{"snippet":"<i>Hi</i>"}
```

Syntax tree

```text
Document
  Tag "aside"
    Output "== snippet"
  Text "|!"
```

HTML

```html
<aside><i>Hi</i></aside>!
```

### Line endings

Slimi recognizes LF, CRLF and a lone CR as line breaks. Slim 5.2.2 recognizes only LF and CRLF. JSON strings preserve the exact carriage returns in this example.

#### A lone carriage return

Slim (JSON)

```json
"div\r  p hi\r"
```

Syntax tree

```text
Document
  Tag "div"
    Tag "p"
      Text "hi"
```

HTML

```html
<div><p>hi</p></div>
```

Slim 5.2.2 HTML (JSON)

```json
"<div>\r  p hi\r</div>"
```

## Embedded code

The `enable_engines`, `disable_engines` and `js_wrapper` options affect embedded output. A disabled engine raises `Slimi::Errors::CompileError`.

Slimi parses `asciidoc:`, `coffee:`, `markdown:`, `rdoc:`, `sass:`, `scss:` and `textile:` without loading converters. Conversion requires Tilt and the corresponding converter. Missing dependencies raise `Slimi::Errors::CompileError` at conversion time.

Slimi converts static Markdown at compile time. For interpolated Markdown, each render evaluates expressions once in source order, joins their values with the literal text and passes the complete source to Tilt with the `markdown` options. The converter receives no interpolation placeholders.

For interpolated Markdown, supply a plain `markdown` hash. Slimi copies entries into the compiled template by value. Supported keys and values include strings, symbols, integers, finite floats, booleans, `nil`, regular expressions, encodings, arrays and hashes of these types. Hash defaults and subclass behavior are not preserved. Cycles and unsupported values such as callbacks raise `Slimi::Errors::CompileError` during compilation. Static Markdown passes options directly to the converter.

Ordinary interpolation applies HTML escaping before conversion, respecting `disable_escape` and `use_html_safe`. Raw interpolation skips escaping. Slimi inserts the converter's HTML directly. Markdown syntax in either form can change the document structure and link targets. The Rails handler enables `use_html_safe` and appends converter output with `safe_concat`. Tilt templates default to `use_html_safe: false`. Neither integration sanitizes HTML or checks URL schemes. Interpolate only trusted Markdown.

Slimi wraps CoffeeScript output in `script` and Sass and SCSS output in `style`.

### JavaScript

The body can start immediately after the colon. Nested lines keep their relative indentation. Attributes go on the `script` tag, and interpolation escapes HTML.

#### Inline JavaScript after the colon

Slim

```slim
javascript:alert(1)
```

Syntax tree

```text
Document
  Embedded "javascript:"
    Text "alert(1)"
```

HTML

```html
<script>alert(1)</script>
```

#### Space before the embedded colon

Slim

```slim
javascript :
  alert(1)
```

Syntax tree

```text
Document
  Embedded "javascript :"
    Text "  alert(1)"
```

HTML

```html
<script>alert(1)</script>
```

#### Nested JavaScript keeps relative indentation

Slim

```slim
javascript:
  if (a) {
    b
  }
```

Syntax tree

```text
Document
  Embedded "javascript:"
    Text "  if (a) {\n    b\n  }"
```

HTML

```html
<script>if (a) {
  b
}</script>
```

#### JavaScript interpolation is HTML-escaped

Slim

```slim
javascript:
  alert(#{name})
```

Local variables

```json
{"name":"<Ada>"}
```

Syntax tree

```text
Document
  Embedded "javascript:"
    InterpolatedText "  alert(#{name})"
      Text "  alert("
      Interpolation "#{name}"
      Text ")"
```

Interpolations

```json
[[["#{name}",20,27],["name",22,26]]]
```

HTML

```html
<script>alert(&lt;Ada&gt;)</script>
```

#### JavaScript attributes including a delimiter form

Slim

```slim
javascript[type="module"]:
  foo
```

Syntax tree

```text
Document
  Embedded "javascript[type=\"module\"]:"
    Attribute "type=\"module\""
      String "\"module\""
    Text "  foo"
```

HTML

```html
<script type="module">foo</script>
```

#### Inline JavaScript after delimited attributes

Slim

```slim
javascript[type="module"]:foo
```

Syntax tree

```text
Document
  Embedded "javascript[type=\"module\"]:"
    Attribute "type=\"module\""
      String "\"module\""
    Text "foo"
```

HTML

```html
<script type="module">foo</script>
```

### CSS

The `css:` engine wraps its body in a `style` tag.

#### CSS with a type attribute

Slim

```slim
css type="a":
  b
```

Syntax tree

```text
Document
  Embedded "css type=\"a\":"
    Attribute "type=\"a\""
      String "\"a\""
    Text "  b"
```

HTML

```html
<style type="a">b</style>
```

#### CSS interpolation

Slim

```slim
css:
  body { color: #{color}; }
```

Local variables

```json
{"color":"red"}
```

Syntax tree

```text
Document
  Embedded "css:"
    InterpolatedText "  body { color: #{color}; }"
      Text "  body { color: "
      Interpolation "#{color}"
      Text "; }"
```

Interpolations

```json
[[["#{color}",21,29],["color",23,28]]]
```

HTML

```html
<style>body { color: red; }</style>
```

### Ruby

`ruby:` inserts the indented Ruby code into the template.

#### Multi-line Ruby

Slim

```slim
ruby:
  a = 1
  b = 2
= b
```

Syntax tree

```text
Document
  Embedded "ruby:"
    EmbeddedRuby "  a = 1\n  b = 2"
  Output "= b"
```

HTML

```html
2
```

## Syntax errors

The reader removes 👉👈 before parsing. Each diagnostic has zero width at the marked position. Lines start at one and character columns at zero. Compilation must raise a syntax error at the same position.

### Line indicators

#### A Haml tag indicator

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

### Attribute values

#### Missing attribute value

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

#### Missing value after multibyte characters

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

### Indentation

#### Inconsistent indentation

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

## Reading the examples

Run `bundle exec rspec spec/slim_spec.rb` to check all 111 examples. Each level-four heading starts an example. A horizontal rule separates variants. Local variables and options are JSON objects.

Slimi and Slim 5.2.2 must both match the expected HTML byte for byte. The [lone CR example](#line-endings) gives separate expectations. A Slim block includes its final newline. Only the newline immediately before the closing HTML fence is removed. A single blank line represents empty output.

The tree shows Slimi node names without the namespace or `Node` suffix. Tags show their names. Other children show their source slices as JSON strings. Legacy rendering records a historical error for comparison.

The Interpolations block lists pairs in tree order. Each pair describes the full interpolation and its Ruby content as `[text, start, end]` with zero-based byte offsets into the Slim block and an exclusive end. Omitting this section means no interpolations.

The Ruby ranges block lists `[text, start, end]` for each Ruby expression and splat in tree order, using the same offsets. Omitting this section skips that check.

The Diagnostic block gives the message from `Slimi.parse`. The Parse errors block names the diagnostic class under `Slimi::Errors`.

## Compatibility with Slim

The historical comparisons below do not establish parity for all templates. They cover syntax, byte-for-byte rendered output and whether and where invalid input fails. Exception names, inheritance, rescue clauses written for Slim and message wording are outside this scope.

Slimi at [e69018a](https://github.com/r7kamura/slimi/tree/e69018a248bfb2cca316933075b9bac853767fc7) was compared with Slim 5.2.2 separately from the examples above. All 460 HTML results in the default comparison matched byte for byte, including whitespace, attribute order and escaping. No upstream bug exemptions were used.

This comparison predates the removal of the CLI and ERB conversion. It covered Rails and Tilt as well as the [extensions](slim_guide.md#9-extensions).

Rails and Tilt still read `Slimi::Parser.options`. Pass options explicitly to `Slimi.parse` and `Slimi.compile`.

### Known differences

See [Line endings](#line-endings) for the difference in handling a lone carriage return. Complex Ruby expressions such as regular expressions containing braces can confuse interpolation scanning.

The default comparison found matching failure stages and template positions. For expanded attributes the comparison uses the template frame, since internal helper frames differ. The two engines raised their own exception classes for 28 syntax errors and one invalid attribute name. See [error handling](slim_guide.md#11-errors).

A separate set of 1,428 probes produced 1,385 identical HTML results and 43 failures on both sides. Five failures had different exception namespaces.

### Unverified behavior

The open source comparison matched 570 rendered outputs, including 12 empty ones. It used 22 ordinary cases, one real converter case and 547 cases with stubs. Only one case ran with the full application. These results do not establish parity for other application helpers, converter versions, Rails versions or network delivery. The [benchmarks](performance.md) cover eight templates.
