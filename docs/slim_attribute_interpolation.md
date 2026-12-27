# Attribute interpolation

Run `bundle exec rspec spec/attribute_interpolation_spec.rb` to compare the output of Slim 5.2.2 and Slimi with each HTML block.

### Nested Ruby quotes and interpolation inside a quoted attribute

Slim

```slim
span title="Page #{"#{2 + 3}" + " of 8"}!"
```

HTML

```html
<span title="Page 5 of 8!"></span>
```

## Escaping

The attribute operator controls the literal text. With `=`, a literal ampersand becomes `&amp;`. With `==`, the literal `&amp;` stays intact. In both cases, `#{...}` escapes the interpolated value once and `#{{...}}` inserts it verbatim. The last example deliberately produces invalid HTML to show the raw quote.

### Escaped interpolation with either attribute operator

Slim

```slim
span title="A&#{'"<&>'}" data-label=="A&amp;#{'"<&>'}"
```

HTML

```html
<span data-label="A&amp;&quot;&lt;&amp;&gt;" title="A&amp;&quot;&lt;&amp;&gt;"></span>
```

### Raw interpolation with either attribute operator

Slim

```slim
span title="A&#{{'"<&>'}}" data-label=="A&amp;#{{'"<&>'}}"
```

HTML

```html
<span data-label="A&amp;"<&>" title="A&amp;"<&>"></span>
```
