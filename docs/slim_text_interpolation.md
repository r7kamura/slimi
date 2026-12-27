# Text interpolation

Run `bundle exec rspec spec/text_interpolation_spec.rb` to compare the output of Slim 5.2.2 and Slimi with each HTML block.

### Quoted interpolation on the same line as the pipe

Slim

```slim
p
  | Track "#{2 + 3}"
```

HTML

```html
<p>Track "5"</p>
```

### Quoted interpolation on the line after the pipe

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

### Escaped interpolation at the start of tag text

Slim

```slim
p #{2 + 3} tracks
p \#{2 + 3} tracks
```

HTML

```html
<p>5 tracks</p><p>#{2 + 3} tracks</p>
```

### Escaped interpolation in the middle of tag text

Slim

```slim
p Play #{2 + 3} tracks
p Play \#{2 + 3} tracks
```

HTML

```html
<p>Play 5 tracks</p><p>Play #{2 + 3} tracks</p>
```
