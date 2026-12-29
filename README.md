# Slimi

Slimi is a [Slim](https://github.com/slim-template/slim) parser and compiler for Ruby.

## Installation

Slimi 1.x requires Ruby 3.3 or later. Add Slimi to your Gemfile:

```ruby
gem 'slimi', '~> 1.0'
```

## Usage

Load Slimi after `Rails::Railtie` to register the `.slim` view handler. See [Upgrading from 0.11](docs/public_api.md#upgrading-from-011) if you use the old parser or engine.

```slim
/ app/views/posts/show.html.slim
article
  h1 = @post.title
  p = @post.body
```

See the [Slim guide](docs/slim_guide.md) for syntax and examples.
See the [1.x public API](docs/public_api.md) for compatibility guarantees.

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

Slimi tracks the source location of each node. Tools can use these locations to inspect and autocorrect Ruby code in Slim templates.

## Performance

We compared Slimi 1.0.0 with Slim 5.2.2 using a typical Slim template on Ruby 4.0.10 with YJIT enabled.

```text
Throughput (higher is faster)

Parse    Slim   ██                             1.00×
         Slimi  ███████████                    4.60×

Compile  Slim   ██                             1.00×
         Slimi  ████████████████████████████  11.94×

Render   Slim   ██                             1.00×
         Slimi  ████                           1.47×
```

Compilation includes parsing. Rendering uses precompiled templates. See [detailed benchmark results](docs/performance.md).
