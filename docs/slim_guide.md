# Slim guide

Slim turns indented text and Ruby expressions into HTML. Each Slim example is a complete template followed by its output in Slimi’s default XHTML format. Render only trusted templates because they execute Ruby.

- [1 Elements and nesting](#1-elements-and-nesting)
- [2 Text and comments](#2-text-and-comments)
- [3 Attributes](#3-attributes)
- [4 Ruby and escaping](#4-ruby-and-escaping)
- [5 Control flow](#5-control-flow)
- [6 Whitespace](#6-whitespace)
- [7 Embedded code](#7-embedded-code)
- [8 Output format](#8-output-format)
- [9 Extensions](#9-extensions)
- [10 Parsing](#10-parsing)
- [11 Errors](#11-errors)
- [12 Tilt](#12-tilt)

See the [Slim specification](slim_specification.md) for more examples, exact output and compatibility limits.

<a name="elements-and-nesting"></a>

## 1 Elements and nesting

### 1.1 Tags

Write a tag name at the left margin. Slim supplies the closing tag.

Slim

```slim
p
```

HTML

```html
<p></p>
```

---

Leave a space after the name to put text inside the element.

Slim

```slim
p News
```

HTML

```html
<p>News</p>
```

### 1.2 Children and siblings

Indent a line to make it a child of the preceding element.

Slim

```slim
article
  h1 News
```

HTML

```html
<article><h1>News</h1></article>
```

---

Align siblings at the same depth. Return to the left margin to end the article before the footer.

Slim

```slim
article
  h1 News
  p Updated today
footer Archive
```

HTML

```html
<article><h1>News</h1><p>Updated today</p></article><footer>Archive</footer>
```

### 1.3 Inline nesting

Use a colon followed by a space to nest a single child on the same line.

Slim

```slim
p: strong New
```

HTML

```html
<p><strong>New</strong></p>
```

### 1.4 Void elements

Void elements have no content. The default XHTML format adds a slash to the opening tag.

Slim

```slim
br
```

HTML

```html
<br />
```

### 1.5 Document type

Start a document with `doctype html` to emit the HTML5 declaration.

Slim

```slim
doctype html
html
  body Hello
```

HTML

```html
<!DOCTYPE html><html><body>Hello</body></html>
```

### 1.6 Classes and IDs

Append a dot and a class name to the tag. Repeat the dot to add another class.

Slim

```slim
article.post.featured News
```

HTML

```html
<article class="post featured">News</article>
```

---

Use `#` for an ID. Put the shortcuts directly after the tag name.

Slim

```slim
article#latest.post News
```

HTML

```html
<article class="post" id="latest">News</article>
```

---

Omit the tag name to get a `div`. Either shortcut can start the line.

Slim

```slim
#feed
  .post News
```

HTML

```html
<div id="feed"><div class="post">News</div></div>
```

<a name="text-and-comments"></a>

## 2 Text and comments

### 2.1 Text lines

Start a line with `|` to write text where Slim would otherwise read a tag name.

Slim

```slim
p
  | Read the guide.
```

HTML

```html
<p>Read the guide.</p>
```

---

The pipe also lets you start text with a character that usually introduces Ruby code.

Slim

```slim
p
  | = total
```

HTML

```html
<p>= total</p>
```

### 2.2 Slim comments

Start a line with `/` to omit it and its indented children from the output.

Slim

```slim
article
  / Draft
    p Work in progress
  p Published
```

HTML

```html
<article><p>Published</p></article>
```

### 2.3 HTML comments

Use `/!` to keep a comment in the HTML.

Slim

```slim
/! End of article
```

HTML

```html
<!--End of article-->
```

---

Indented lines inside an HTML comment become comment text.

Slim

```slim
/!
  p Draft
```

HTML

```html
<!--p Draft-->
```

### 2.4 Conditional comments

Use `/[...]` for a legacy browser condition. Slim renders the nested tags inside the comment.

Slim

```slim
/[if IE]
  p Legacy browser
```

HTML

```html
<!--[if IE]><p>Legacy browser</p><![endif]-->
```

<a name="attributes"></a>

## 3 Attributes

### 3.1 Quoted values

Write a space after the tag name and quote a literal attribute value. Text after the attributes becomes the link label.

Slim

```slim
a href="/posts" All posts
```

HTML

```html
<a href="/posts">All posts</a>
```

---

Separate attributes with spaces. Slimi sorts the attributes in this example by name.

Slim

```slim
a title="All posts" href="/posts" Archive
```

HTML

```html
<a href="/posts" title="All posts">Archive</a>
```

### 3.2 Delimiters

Surround the attributes with parentheses to mark where the list ends. Here `x=1` is link text.

Slim

```slim
a(href="/posts") x=1
```

HTML

```html
<a href="/posts">x=1</a>
```

---

Inside the delimiters you can put each attribute on its own line.

Slim

```slim
input(
  type="text"
  name="query"
)
```

HTML

```html
<input name="query" type="text" />
```

---

Square brackets and braces work too.

Slim

```slim
p[lang="en"] Hello
p{lang="fr"} Bonjour
```

HTML

```html
<p lang="en">Hello</p><p lang="fr">Bonjour</p>
```

### 3.3 Ruby values

Leave a Ruby expression unquoted. The dash runs an assignment without printing its result.

Slim

```slim
- label = "A&B"
input value=label
```

HTML

```html
<input value="A&amp;B" />
```

---

Wrap an expression containing spaces in parentheses.

Slim

```slim
input value=(2 + 3)
```

HTML

```html
<input value="5" />
```

### 3.4 Boolean attributes

A true value produces an empty attribute in XHTML.

Slim

```slim
input disabled=true
```

HTML

```html
<input disabled="" />
```

---

A false or nil value drops the attribute.

Slim

```slim
input disabled=false title=nil
```

HTML

```html
<input />
```

---

Inside a delimited list a bare name stands for a true value.

Slim

```slim
input(disabled)
```

HTML

```html
<input disabled="" />
```

### 3.5 Class lists

Combine a class shortcut with a `class` attribute. Slimi joins the names with a space.

Slim

```slim
p.note class="urgent" Read this
```

HTML

```html
<p class="note urgent">Read this</p>
```

---

Use an array to add a class conditionally. Return `nil` to omit a name. An entry of `false` would add the literal class `false`.

Slim

```slim
- selected = false
li class=["item", (selected ? "active" : nil)] Home
```

HTML

```html
<li class="item">Home</li>
```

### 3.6 Attribute hashes

Prefix a hash with `*` to expand its entries into attributes.

Slim

```slim
- attrs = { href: "/posts", title: "All posts" }
a*attrs Archive
```

HTML

```html
<a href="/posts" title="All posts">Archive</a>
```

---

Use the same syntax alongside a shortcut and a literal attribute.

Slim

```slim
- attrs = { "aria-label" => "Close" }
button.icon type="button" *attrs X
```

HTML

```html
<button aria-label="Close" class="icon" type="button">X</button>
```

<a name="ruby-and-escaping"></a>

## 4 Ruby and escaping

### 4.1 Expression output

Start a line with `=` to print the result of a Ruby expression.

Slim

```slim
= 2 + 3
```

HTML

```html
5
```

---

Place `=` after a tag to put the result inside it.

Slim

```slim
p = 2 + 3
```

HTML

```html
<p>5</p>
```

---

Use `-` for setup. The assignment produces no HTML of its own.

Slim

```slim
- count = 3
p = count * 2
```

HTML

```html
<p>6</p>
```

### 4.2 Escaped and raw output

By default `=` escapes HTML characters so the browser displays the markup as text.

Slim

```slim
- badge = "<b>New</b>"
p = badge
```

HTML

```html
<p>&lt;b&gt;New&lt;/b&gt;</p>
```

---

Use `==` only for trusted HTML. Here the browser renders a bold label.

Slim

```slim
- badge = "<b>New</b>"
p == badge
```

HTML

```html
<p><b>New</b></p>
```

### 4.3 Text interpolation

Put `#{...}` inside text to insert a value without splitting the sentence.

Slim

```slim
- name = "Ada"
p Hello, #{name}!
```

HTML

```html
<p>Hello, Ada!</p>
```

---

Each pair of braces contains a Ruby expression.

Slim

```slim
- count = 3
p #{count} pairs make #{count * 2} socks.
```

HTML

```html
<p>3 pairs make 6 socks.</p>
```

### 4.4 Literal markers

Put a backslash before the hash to print the interpolation marker literally.

Slim

```slim
p Write \#{name} here.
```

HTML

```html
<p>Write #{name} here.</p>
```

### 4.5 Escaping inside text

Interpolation escapes the result just like `=`.

Slim

```slim
- badge = "<b>New</b>"
p Label: #{badge}
```

HTML

```html
<p>Label: &lt;b&gt;New&lt;/b&gt;</p>
```

---

Double the braces to insert trusted markup within a sentence.

Slim

```slim
- badge = "<b>New</b>"
p Label: #{{badge}}
```

HTML

```html
<p>Label: <b>New</b></p>
```

### 4.6 Attribute interpolation

Interpolate part of a quoted value to build a path.

Slim

```slim
- number = 7
a href="/posts/#{number}" Read
```

HTML

```html
<a href="/posts/7">Read</a>
```

---

Slimi escapes special characters in the interpolated value.

Slim

```slim
- name = "A&B"
p title="By #{name}" News
```

HTML

```html
<p title="By A&amp;B">News</p>
```

### 4.7 Raw attribute values

Use `==` after an attribute name for a trusted, already escaped value. Untrusted values can break out of the quotes.

Slim

```slim
- label = "A&amp;B"
input value==label
```

HTML

```html
<input value="A&amp;B" />
```

<a name="control-flow"></a>

## 5 Control flow

### 5.1 Conditions

Start a Ruby condition with `-` and indent its body. Moving back out closes the block, so omit `end`.

Slim

```slim
- published = true
- if published
  p Published
p Archive
```

HTML

```html
<p>Published</p><p>Archive</p>
```

---

Use `unless` to skip the body when a condition is true. The following sibling still renders.

Slim

```slim
- published = true
- unless published
  p Draft
p Archive
```

HTML

```html
<p>Archive</p>
```

### 5.2 Alternatives

Align `else` with the opening `if`. Only the selected branch contributes HTML.

Slim

```slim
- signed_in = false
- if signed_in
  a href="/account" Account
- else
  a href="/login" Log in
```

HTML

```html
<a href="/login">Log in</a>
```

### 5.3 Loops

Indent the repeated elements under `each`. Each iteration has its own value of `name`.

Slim

```slim
ul
  - ["A&B", "C"].each do |name|
    li = name
```

HTML

```html
<ul><li>A&amp;B</li><li>C</li></ul>
```

---

Move back out to render a sibling once after the loop.

Slim

```slim
- 2.times do |index|
  p = index + 1
footer Done
```

HTML

```html
<p>1</p><p>2</p><footer>Done</footer>
```

<a name="whitespace"></a>

## 6 Whitespace

### 6.1 Adjacent elements

Indentation defines the tree. Slimi adds no space between these siblings, so the words run together.

Slim

```slim
p
  strong Read
  em now
```

HTML

```html
<p><strong>Read</strong><em>now</em></p>
```

### 6.2 Spaces around tags

Put `>` after the tag name to add a space after the closing tag.

Slim

```slim
p
  strong> Read
  em now
```

HTML

```html
<p><strong>Read</strong> <em>now</em></p>
```

---

Put `<` after the name to add a space before the opening tag.

Slim

```slim
p
  | Read
  em< now
```

HTML

```html
<p>Read <em>now</em></p>
```

---

Combine both markers to separate a link from the words on either side.

Slim

```slim
p
  | Read
  a<> href="/guide" the guide
  | first.
```

HTML

```html
<p>Read <a href="/guide">the guide</a> first.</p>
```

### 6.3 Spaces after text

Start a line with a single quote instead of a pipe to append a space to the text.

Slim

```slim
p
  ' Read
  strong now
```

HTML

```html
<p>Read <strong>now</strong></p>
```

### 6.4 Spaces after Ruby output

Use `=>` to append a space after an expression inside the paragraph.

Slim

```slim
p
  => "Read"
  strong now
```

HTML

```html
<p>Read <strong>now</strong></p>
```

### 6.5 Line breaks

Align continuation text with the first character after the pipe to keep a newline in a preformatted block.

Slim

```slim
pre
  | First
    Second
```

HTML

```html
<pre>First
Second</pre>
```

<a name="embedded-code"></a>

## 7 Embedded code

Slimi parses `asciidoc:`, `coffee:`, `markdown:`, `rdoc:`, `sass:`, `scss:` and `textile:` without loading converters. Install Tilt and a converter for each engine you use. A missing converter raises `Slimi::Errors::CompileError` when conversion runs.

Slimi converts static Markdown during compilation and interpolated Markdown on each render. With kramdown, `markdown: # Hello #{name}` produces a heading with ID `hello-alice` for `Alice`. Both `#{name}` and `#{{name}}` supply Markdown source. For example, `**Alice**` becomes strong text. Links and blank lines can introduce links and new paragraphs. Review existing fragment links and any values you expected to display literally when migrating from Slim 5.2.2 or earlier Slimi behavior.

By default, Slimi HTML-escapes `#{value}` before conversion. Raw `#{{value}}` and `disable_escape: true` skip this step. The Rails handler also trusts HTML-safe values. For Slimi templates rendered through Tilt, set `use_html_safe: true` to enable that behavior. With kramdown, `<b>A</b>` displays as text with default escaping and renders in bold with raw interpolation. The converter can normalize entities, including turning escaped quotes back into quotes in text, and can complete unclosed HTML tags.

Only interpolate trusted Markdown. For example, kramdown 2.6.1 turns `[link](javascript:example)` into a link with a `javascript:` URL even through ordinary interpolation. Rails appends the converted HTML directly to its output buffer. HTML escaping does not restrict Markdown syntax, validate link destinations or sanitize the resulting HTML. Keep untrusted plain text outside the block in an escaped Slim expression. If accepting user Markdown, sanitize the converted HTML with an appropriate element, attribute and URL policy before displaying it.

### 7.1 Ruby

Use `ruby:` to run several lines of Ruby. The following paragraph prints the result.

Slim

```slim
ruby:
  count = 3
  total = count * 2
p = total
```

HTML

```html
<p>6</p>
```

### 7.2 JavaScript

Write a short script after `javascript:`. Slimi supplies the script element.

Slim

```slim
javascript: alert("Hello");
```

HTML

```html
<script>alert("Hello");</script>
```

---

Indent a longer script beneath the engine name. Relative indentation survives inside the script.

Slim

```slim
javascript:
  if (ready) {
    start();
  }
```

HTML

```html
<script>if (ready) {
  start();
}</script>
```

### 7.3 CSS

Use `css:` for a style element.

Slim

```slim
css:
  p { color: navy; }
```

HTML

```html
<style>p { color: navy; }</style>
```

---

Interpolation also works in embedded text. Use a trusted CSS value here because HTML escaping alone cannot validate CSS.

Slim

```slim
- color = "navy"
css:
  p { color: #{color}; }
```

HTML

```html
<style>p { color: navy; }</style>
```

<a name="output-format"></a>

## 8 Output format

`Slimi.compile` returns Ruby source. Use a symbol for the format. For XML, pass `format: :xml`. A string such as `"xml"` raises `ArgumentError`. XHTML is the default. HTML minimizes boolean attributes and omits the closing slash on void elements.

Ruby

```ruby
require 'slimi'

source = 'input disabled=true'
p eval(Slimi.compile(source))
p eval(Slimi.compile(source, format: :html))
```

Output

```text
"<input disabled=\"\" />"
"<input disabled>"
```

<a name="extensions"></a>

## 9 Extensions

Rails and Tilt use `Slimi::Parser.options` as defaults. Explicit options replace whole values, including the entire `shortcut` map. Direct calls to `Slimi.compile` and `Slimi.parse` ignore these global settings.

Pass options to `Slimi.compile` for each template.

| Extension | Options |
| --- | --- |
| Includes | `include_dirs: [Dir.pwd, '.']` |
| Logic-less mode | `logic_less: true` |
| Smart text | `smart_text: true` |
| Translation | `tr: true, tr_fn: '::Slimi::Translator.i18n_text'` |

For translation, load I18n and require `slimi/translator`.

### 9.1 Smart text

With smart text enabled, Slimi escapes special characters even in literal text. Pass the option when compiling the template.

Ruby

```ruby
require 'slimi'

puts eval(Slimi.compile('p <&', smart_text: true))
```

HTML

```html
<p>&lt;&amp;</p>
```

<a name="parsing"></a>

## 10 Parsing

`Slimi.parse` builds a syntax tree without executing Ruby. Check `result.success?` before traversing it.

Ruby

```ruby
require 'slimi'

result = Slimi.parse("p = user.name\n")
abort result.errors.first.message unless result.success?
output = result.document.each_descendant(type: Slimi::OutputNode).first
puts output.content_location.slice
```

Output

```text
user.name
```

See the [public API](public_api.md#reading-the-syntax-tree) for traversal order, filters and offset units.

Use `Slimi::RubyNode` to collect Ruby expressions, including those in attributes and interpolations. Read the original text from `content_location`. The parser may join lines or remove indentation in `ruby_source`.

```ruby
result.document.each_descendant(type: Slimi::RubyNode) do |node|
  location = node.content_location
  puts location.slice
end
```

For control and output nodes, use `operator_location` for the marker and `content_location` for the Ruby. Pair `start_character_offset...end_character_offset` with `String#[]` and `start_byte_offset...end_byte_offset` with `String#byteslice`.

Only apply corrections after a successful parse. When formatting diagnostics yourself, use `detail` and `filename` separately to avoid repeating the filename.

<a name="errors"></a>

## 11 Errors

Parser diagnostics in `result.errors` and syntax errors from `Slimi.compile` use one-based lines and zero-based character columns. Slimi defines its own exceptions under `Slimi::Errors`.

- `Slimi.compile` raises `Slimi::TemplateError` with the original diagnostic. Rails and Tilt raise `Slimi::Parser::SyntaxError` with the template filename.
- `SlimSyntaxError` reports invalid syntax.
- `CompileError` covers missing includes and disabled engines.
- `RenderError` covers invalid attribute names and duplicate attributes.

<a name="tilt"></a>

## 12 Tilt

Add `gem 'tilt'` to your Gemfile and run `bundle install` to render with locals through Tilt.

Ruby

```ruby
require 'slimi/tilt'

template = Tilt['slimi'].new(format: :html) { 'input(disabled value=name)' }
puts template.render(Object.new, name: 'A&B')
```

HTML

```html
<input disabled value="A&amp;B">
```
