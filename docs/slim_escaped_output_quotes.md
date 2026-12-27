# Escaped output quotes

Run `bundle exec rspec spec/escaped_output_quotes_spec.rb` to compare the output of Slim 5.2.2 and Slimi with each HTML block.

Inside a tag, `=` preserves newlines in a Ruby string and escapes HTML tags and quotes.

### Double quotes after a newline

Slim

```slim
pre = "Status:\n<em>\"Ready\"</em>"
```

HTML

```html
<pre>Status:
&lt;em&gt;&quot;Ready&quot;&lt;/em&gt;</pre>
```

### Single quotes around a multiline string

Slim

```slim
p = "'<b>First</b>\nLast'"
```

HTML

```html
<p>&#39;&lt;b&gt;First&lt;/b&gt;
Last&#39;</p>
```
