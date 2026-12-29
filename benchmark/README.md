# Benchmark

These scripts compare Slim and Slimi with the same templates.

## Setup

Run this command from the repository root.

```
bundle install
```

## Run

```
bundle exec ruby benchmark/parse.rb
bundle exec ruby benchmark/compile.rb
bundle exec ruby benchmark/render.rb
```

Each script reads the files in benchmark/templates in name order. Loading those files is outside the measured section. Templates assign their own values, and both engines use their default options. Before timing, `parse.rb` checks that both parsers accept each template and reports any Slimi diagnostics. `render.rb` checks that both engines produce byte-identical HTML, including spaces and HTML entities.

## Measurements

Each script uses benchmark-ips to compare iterations per second for each template.

- parse.rb compares Slim::Parser.new.call with Slimi.parse.
- compile.rb compares Slim::Engine.new.call with Slimi.compile. Both calls include parsing.
- render.rb compiles each template once, then compares repeated rendering of the compiled methods. Rendering includes building the sample data.

## Templates

- `static.slim` uses only nested tags and literal text.
- `interpolation.slim` combines Japanese text, arithmetic and a title that needs HTML escaping.
- `attributes.slim` writes the link attributes on one line.
- `multiline.slim` splits the same attributes across lines.
- `dynamic_attributes.slim` passes the same attributes as a Hash at runtime.
- `control_flow.slim` uses a conditional and a loop.
- `whitespace.slim` adds spaces on both sides of a link between two text blocks.
- `typical.slim` renders a three-post index with navigation, a title and numbered posts.
