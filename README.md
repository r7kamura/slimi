# Slimi

Slimi is a [Slim](https://github.com/slim-template/slim) parser and compiler for Ruby.

## Installation

To try the unreleased v1 on Ruby 3.3 or later, add Slimi to your Gemfile and run `bundle install`.

```ruby
gem 'slimi', github: 'r7kamura/slimi', branch: 'v1'
```

If you're upgrading from Slimi 0.11, see the [migration guide](docs/migration.md).

## Usage

In Rails, Slimi automatically renders `.slim` views such as `app/views/posts/show.html.slim`.

```slim
article
  h1 = @post.title
  p = @post.body
```

See the [Slim guide](docs/slim_guide.md) for syntax and examples. Check [compatibility with Slim](docs/slim_specification.md#compatibility-with-slim) before switching.

## Syntax tree

This simplified tree shows byte ranges for the example above, including its final newline.

```text
Document (0...44)
└── TagNode "article" (0...7)
    ├── TagNode "h1" (10...12)
    │   └── OutputNode (13...26)
    │       └── content "@post.title" (15...26)
    └── TagNode "p" (29...30)
        └── OutputNode (31...43)
            └── content "@post.body" (33...43)
```

[Slimi.parse](docs/syntax_tree.md) tracks the source location of each node so tools such as [rubocop-slim](https://github.com/r7kamura/rubocop-slim) can inspect Ruby code in Slim templates.

## Performance

We compared Slim 5.2.2 and Slimi at [f7e7acd](https://github.com/r7kamura/slimi/tree/f7e7acdb1224330d21f36284ee02320be690724e) on a [post index](benchmark/templates/typical.slim) with three posts, using Ruby 4.1.0 with YJIT enabled.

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
