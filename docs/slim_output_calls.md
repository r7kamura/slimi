# Output calls

Run `bundle exec rspec spec/output_calls_spec.rb` to check these examples. Each level-three heading starts an example. Local variables are JSON objects.

The renderer receives the final newline of each Slim block. The HTML block's last newline closes the line before the fence. All other whitespace must match exactly.

A Ruby output line can call a method with no arguments, with parentheses, without parentheses, or with keyword arguments. A postfix `if` keeps the call when the condition is true and skips it when the condition is false. The surrounding tag still renders.

## Original output calls

### Original call with no arguments

Slim

```slim
p
  = hello_world
```

HTML

```html
<p>Hello World from @env</p>
```

### Original call after a true postfix if

Slim

```slim
p
  = hello_world if true
```

HTML

```html
<p>Hello World from @env</p>
```

### Original call with parentheses

Slim

```slim
p
  = hello_world("Hello Ruby!")
```

HTML

```html
<p>Hello Ruby!</p>
```

### Original call without parentheses

Slim

```slim
p
  = hello_world "Hello Ruby!"
```

HTML

```html
<p>Hello Ruby!</p>
```

### Original call with a keyword argument

Slim

```slim
p
  = hello_world "Hello Ruby!", dummy: "value"
```

HTML

```html
<p>Hello Ruby!dummy value</p>
```

## Independent output calls

### Call with no arguments

Slim

```slim
p
  = shout
```

HTML

```html
<p>Hello</p>
```

### True postfix if keeps the call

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

### False postfix if skips the call and keeps the tag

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

### Call with parentheses

Slim

```slim
p
  = shout("Hi")
```

HTML

```html
<p>Hi</p>
```

### Call without parentheses

Slim

```slim
p
  = shout "Hi"
```

HTML

```html
<p>Hi</p>
```

### Call with a keyword argument and no parentheses

Slim

```slim
p
  = shout "Hi", extra: "!"
```

HTML

```html
<p>Hiextra !</p>
```

### Call with a keyword argument and parentheses

Slim

```slim
p
  = shout("Hi", extra: "!")
```

HTML

```html
<p>Hiextra !</p>
```
