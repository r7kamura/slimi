# Slim specification

Start with the [Slim guide](slim_guide.md) for a walkthrough. The [test suite](../spec/slim_spec.rb) checks 110 examples here.

| Section | Examples | Checks |
| --- | ---: | --- |
| [Rendering](#rendering) | 79 | Slim 5.2.2 and Slimi HTML |
| [Syntax trees](#syntax-trees) | 27 | Slimi HTML, node structure and source ranges |
| [Diagnostics](#diagnostics) | 4 | Slimi parser diagnostics and compiler exceptions |

## Compatibility with Slim

Compatibility covers syntax, byte-for-byte rendered output and whether and where invalid input fails. Exception names, inheritance, rescue clauses written for Slim and message wording are outside this scope.

The [v1 candidate](https://github.com/r7kamura/slimi/tree/e69018a248bfb2cca316933075b9bac853767fc7) was compared with Slim 5.2.2 separately from the 110 examples below. All 460 HTML results in the default comparison matched byte for byte, including whitespace, attribute order and escaping. No upstream bug exemptions were used.

| Inputs | HTML | Exceptions | Other checks |
| --- | ---: | ---: | --- |
| [Upstream tests](https://github.com/slim-template/slim/tree/87c6821/test) | 385 | 38 | 1 ERB, 3 API, 13 CLI |
| [Regression cases](../spec/support/compare_slim.rb) | 35 | 16 | |
| Option combinations | 40 | 2 | |

These historical results predate the removal of the CLI, ERB conversion and global engine settings. The 533 cases include the following integrations and extensions. A second pass with explicit settings covered 412 upstream cases and all 93 regression and option cases. The two passes overlap.

- Include (2), logic-less mode (22), smart text (11) and translation (4) were exercised with their extensions loaded. See [extension setup](slim_guide.md#extensions).
- The embedded tests covered Markdown interpolation and AsciiDoc with converters installed. Slimi now reports an unavailable Tilt engine with `Slimi::Errors::CompileError`.
- Tilt registration and ten Sinatra cases used the `.slim` extension. The Sinatra comparison registered the Slimi adapter.
- All 15 Rails cases matched, including `thread_options`. A separate streaming check matched the body and all seven chunks.

### Known differences

The default comparison found matching failure stages and template positions. For expanded attributes the comparison uses the template frame, since internal helper frames differ. The two engines raised their own exception classes for 28 syntax errors and one invalid attribute name. See [error handling](migration.md#handle-invalid-input).

All 42 CLI invocations agreed on exit status. Help and version output differed twice, traces three times and generated Ruby for compile and Rails eight times. Executing the generated code gave matching results in all 12 checks, including ERB. Compare rendered bytes if you cache generated code.

A separate set of 1,428 probes produced 1,385 identical HTML results and 43 failures on both sides. Five failures had different exception namespaces.

### Unverified behavior

The open source comparison matched 570 rendered outputs, including 12 empty ones. It used 22 ordinary cases, one real converter case and 547 cases with stubs. Only one case ran with the full application. These results do not establish parity for other application helpers, converter versions, Rails versions or network delivery. The [benchmarks](performance.md) cover eight templates.

## Reading the examples

Run `bundle exec rspec spec/slim_spec.rb` to check these examples. Each level-four heading starts an example. A horizontal rule separates examples under the same heading. Local variables and options are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

Examples in [Rendering](#rendering) compare both Slim 5.2.2 and Slimi with the expected HTML byte for byte. A single blank line in an HTML block represents empty output.

Each example in [Syntax trees](#syntax-trees) must match both the HTML rendered by Slimi and the entire syntax tree. Legacy rendering records the historical error for comparison. Two spaces indicate one level of nesting. Names omit the Slimi namespace and Node suffix. Tags show their name. Other children show their source slice as a JSON string.

Interpolations lists pairs in tree order. Each pair describes the full interpolation and its Ruby content as `[text, start, end]` with zero-based byte offsets into the Slim block and an exclusive end. Omitting this section means no interpolations.

Ruby ranges lists `[text, start, end]` for each Ruby expression and splat in tree order, using the same offsets. Omitting this section skips that check.

[Diagnostics](#diagnostics) check both parsing and compilation. The Diagnostic block gives the single message expected from `Slimi.parse`. Parse errors identifies the diagnostic class within `Slimi::Errors`. The reader removes `👉👈` before parsing. The diagnostic must have zero width at that position. Lines start at one and character columns at zero. The test checks the same line and column on the engine exception.

Slim uses bare tag names where Haml uses a percent sign. Slim's `<>` adds spaces outside a tag.

## Rendering

### Attribute interpolation

#### Nested Ruby quotes and interpolation inside a quoted attribute

Slim

```slim
span title="Page #{"#{2 + 3}" + " of 8"}!"
```

HTML

```html
<span title="Page 5 of 8!"></span>
```

### Escaping

The attribute operator controls the literal text. With `=`, a literal ampersand becomes `&amp;`. With `==`, the literal `&amp;` stays intact. In both cases, `#{...}` escapes the interpolated value once and `#{{...}}` inserts it verbatim. The last example deliberately produces invalid HTML to show the raw quote.

#### Escaped interpolation with either attribute operator

Slim

```slim
span title="A&#{'"<&>'}" data-label=="A&amp;#{'"<&>'}"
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

HTML

```html
<span data-label="A&amp;"<&>" title="A&amp;"<&>"></span>
```

### Slim comments

A Slim comment `/` omits its nested body from HTML. An HTML comment `/!` keeps nested lines as comment text. An IE conditional comment `/[...]` renders nested tags inside `<!--[...]>...<![endif]-->`. A sibling after any of these comments stays outside the comment.

#### Nested tag omitted by a Slim comment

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

#### Nested line kept as HTML comment text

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

#### Nested tag kept inside an IE conditional comment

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

### Condition with a when string

A string `'when'` inside an `unless` condition is Ruby, not a `case`/`when` branch. When the `unless` condition is true, the following body renders after the body of the preceding `if`. When it is false, that body is skipped. Spaces after the text pipe stay in the HTML, including a leading space on the body that continues from the preceding `if`.

#### Original unless with a when string in the condition

Slim

```slim
- if true
  | Hello

- unless 'when' == nil
  |  world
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

HTML

```html
Helloworld
```

### Slim consecutive conditions

Two `if` lines nested in the same tag are evaluated separately. When both conditions are true, both bodies render in order. A false condition skips only its own body. A sibling after the two conditions stays after whichever bodies rendered. Nested `if`/`else` is out of scope.

#### Original consecutive conditionals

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

HTML

```html
<div><span>After</span></div><footer>Next</footer>
```

### Slim control loop

A control line such as `- 3.times` repeats the nested body. The `do` keyword is optional. A sibling after the loop stays outside the repeated body, including when the loop runs zero times.

#### Nested tags repeated by times with do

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

#### Nested tags repeated by times without do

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

#### Following sibling after zero iterations with do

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

#### Following sibling after zero iterations without do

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

### Slim empty conditions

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

HTML

```html

```

### Slim empty output if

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

HTML

```html

```

### Escaped output quotes

Inside a tag, `=` preserves newlines in a Ruby string and escapes HTML tags and quotes.

#### Double quotes after a newline

Slim

```slim
pre = "Status:\n<em>\"Ready\"</em>"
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

HTML

```html
<p>&#39;&lt;b&gt;First&lt;/b&gt;
Last&#39;</p>
```

### Slim identifier ending in do

A Ruby identifier that ends in `do` is not a block. Assignment, output, and non-output references keep that name intact. A sibling after any of these lines stays outside a block.

#### Original variable ending in do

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

#### Assignment and output of a variable ending in do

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

#### Non-output reference of a variable ending in do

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

HTML

```html
<section><p>7</p><span>After</span></section><footer>Next</footer>
```

### Slim comments, doctypes and embedded engines

A Slim comment `/` omits its nested body from HTML. An HTML comment `/!` keeps nested lines as comment text and consumes at most one space after `/!`. An IE conditional comment `/[...]` renders nested tags inside `<!--[...]>...<![endif]-->`. A sibling after any of these comments stays outside the comment.

`doctype` writes a declaration for the current `format`. The default format is `:xhtml`. `javascript:` and `css:` wrap the nested text in `script` or `style`. The colon may follow optional spaces, and the rest of the header line is the first body line, as in `javascript:alert(1)`. Attributes, including delimiter forms such as `javascript[type="module"]:`, are copied onto that tag. The body may start on the same line after that colon. Nested lines keep their relative indentation after the common indent is removed. `#{...}` is interpolated and HTML-escaped. `ruby:` inserts the nested Ruby into the generated template. `markdown:` needs a Tilt Markdown engine. `coffee:`, `sass:` and other engines that this parser does not treat as embedded blocks raise a parse error. `enable_engines`, `disable_engines` and `js_wrapper` change embedded output. An unknown doctype, a disabled engine, or Markdown interpolation is rejected instead of being omitted.

#### Extra space kept in an HTML comment

Slim

```slim
/!  Hello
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

HTML

```html
<!--Hello &lt;Ada&gt;-->
```

#### HTML5 doctype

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

#### Strict doctype in the default XHTML format

Slim

```slim
doctype strict
```

HTML

```html
<!DOCTYPE html PUBLIC "-//W3C//DTD XHTML 1.0 Strict//EN" "http://www.w3.org/TR/xhtml1/DTD/xhtml1-strict.dtd">
```

#### Inline JavaScript after the colon

Slim

```slim
javascript:alert(1)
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

HTML

```html
<script type="module">foo</script>
```

#### Inline JavaScript after delimited attributes

Slim

```slim
javascript[type="module"]:foo
```

HTML

```html
<script type="module">foo</script>
```

#### CSS with a type attribute

Slim

```slim
css type="a":
  b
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

HTML

```html
<style>body { color: red; }</style>
```

#### Multi-line Ruby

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

### Slim nested conditional

An `if`/`else` nested in a tag renders only the selected child. Both branches have content. A sibling after the branch stays after the selected child. Parent attributes stay on the parent. These examples are distinct from a Slim comment between branches and from an empty branch.

#### Original tag with if and else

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

#### Else branch with a false condition

Slim

```slim
h3.subtitle
  - if false
    a href="#" Title true
  - else
    a href="#" Title false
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

HTML

```html
<article class="card" data-id="42"><h2>Title</h2><a href="/featured">Featured</a><p>After</p></article>
```

### Output calls

A Ruby output line can call a method with no arguments, with parentheses, without parentheses, or with keyword arguments. A postfix `if` keeps the call when the condition is true and skips it when the condition is false. The surrounding tag still renders.

#### Original call with no arguments

Slim

```slim
p
  = hello_world
```

HTML

```html
<p>Hello World from @env</p>
```

#### Original call after a true postfix if

Slim

```slim
p
  = hello_world if true
```

HTML

```html
<p>Hello World from @env</p>
```

#### Original call with parentheses

Slim

```slim
p
  = hello_world("Hello Ruby!")
```

HTML

```html
<p>Hello Ruby!</p>
```

#### Original call without parentheses

Slim

```slim
p
  = hello_world "Hello Ruby!"
```

HTML

```html
<p>Hello Ruby!</p>
```

#### Original call with a keyword argument

Slim

```slim
p
  = hello_world "Hello Ruby!", dummy: "value"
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

HTML

```html
<p>Hiextra !</p>
```

### Slim output whitespace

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

HTML

```html
<aside><i>Hi</i></aside>!
```

### Text interpolation

#### Quoted interpolation on the same line as the pipe

Slim

```slim
p
  | Track "#{2 + 3}"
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

HTML

```html
<p>Play 5 tracks</p><p>Play #{2 + 3} tracks</p>
```

## Syntax trees

### Elements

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

### HTML attributes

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

## Diagnostics

### Syntax errors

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
