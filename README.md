# Slimi

Slimi is a [Slim](https://github.com/slim-template/slim) parser and compiler for Ruby.

## Installation

Add Slimi to your Gemfile:

```ruby
gem 'slimi'
```

## Usage

In Rails, Slimi automatically renders `.slim` views.

```slim
/ app/views/posts/show.html.slim
article
  h1 = @post.title
  p = @post.body
```

See the [Slim guide](docs/slim_guide.md) for syntax and examples.

## Syntax tree

This simplified tree covers the example above starting at `article`.

```text
@ Document (0...44)
└── body
    └── @ TagNode (0...7)
        ├── name: "article"
        └── body
            ├── @ TagNode (10...12)
            │   ├── name: "h1"
            │   └── body
            │       └── @ OutputNode (13...26)
            │           └── "@post.title"
            └── @ TagNode (29...30)
                ├── name: "p"
                └── body
                    └── @ OutputNode (31...43)
                        └── "@post.body"
```

Slimi tracks the source location of each node. [rubocop-slim](https://github.com/r7kamura/rubocop-slim) uses these locations to inspect and autocorrect Ruby code in Slim templates.

## Performance

We compared Slimi at [f7e7acd](https://github.com/r7kamura/slimi/tree/f7e7acdb1224330d21f36284ee02320be690724e) with Slim 5.2.2 using a typical Slim template on Ruby 4.1.0 with YJIT enabled.

```text
Throughput (higher is faster)

Parse    Slim   ██                             1.00×
         Slimi  ████████████                   5.76×

Compile  Slim   ██                             1.00×
         Slimi  ████████████████████████████  14.23×

Render   Slim   ██                             1.00×
         Slimi  ███                            1.28×
```

Compilation includes parsing. Rendering uses precompiled templates. See [detailed benchmark results](docs/performance.md).
