# Compare Slim and Slimi

From the repository root with Ruby 4.0.10 and a full Git checkout, run:

```sh
export BUNDLE_GEMFILE=benchmark/Gemfile
bundle install
bundle exec ruby benchmark/run.rb --check
bundle exec ruby benchmark/run.rb
```

The first run creates a detached worktree in tmp/baseline at the pre-v1
commit pinned in run.rb. Keep it clean. Each run starts separate Ruby
processes for Slim, that baseline and the local lib directory, including
uncommitted edits. All three share the benchmark bundle and the same
templates and locals. The output includes Ruby, YJIT and engine versions.

The quick check parses and compiles each template, prints the rendered
strings and exits unsuccessfully on any byte difference, including spaces
and HTML entities. The full run also reports microseconds per call
(median, minimum, maximum) and median allocated objects per call across
five batches after one warm-up batch. Run on an idle machine.

- parse calls Slimi.parse when available and Parser.new.call otherwise,
  500 times per batch. The initial untimed call checks for diagnostics
  from Slimi.parse and stops the run if any are reported.
- compile calls Slimi.compile when available and Engine.new.call otherwise, 100 times, including parsing.
- render calls a method built once from the generated Ruby 50,000 times.
  This includes passing locals and excludes preparing the data.

Each batch uses the monotonic clock and GC.stat with GC enabled. Loop
and call overhead are included. For a new Slimi API, adapt the entry
points in measure.rb and keep the baseline calls available.
