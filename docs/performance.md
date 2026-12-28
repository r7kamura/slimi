# Performance

These benchmarks compare [Slimi at f7e7acd](https://github.com/r7kamura/slimi/tree/f7e7acdb1224330d21f36284ee02320be690724e) with Slim 5.2.2 on eight [sample templates](https://github.com/r7kamura/slimi/tree/f7e7acdb1224330d21f36284ee02320be690724e/benchmark/templates).

For a comparison with the current checkout, follow the [benchmark instructions](../benchmark/README.md). The current scripts use benchmark-ips and build sample data inside the templates. The results below use the runner at f7e7acd, which passed prepared data as locals.

Each bar shows Slimi's throughput relative to Slim (1.00×) with the same YJIT setting. Each chart has its own scale. Expand the tables for operations per second.

On the [three-post index](https://github.com/r7kamura/slimi/blob/f7e7acdb1224330d21f36284ee02320be690724e/benchmark/templates/typical.slim) with YJIT enabled, Slimi compiled 14.23 times as many templates per second as Slim. When reusing compiled code, Slimi rendered 1.28 times as many pages per second.

## Parse

Each iteration builds a syntax tree with `Slim::Parser.new.call(source)` or `Slimi.parse(source)`.

```text
Throughput (higher is faster)

Template             YJIT  Ratio
Slim                       1.00×  █

attributes           off   8.20×  ████████
                     on   15.31×  ███████████████

control_flow         off   5.76×  ██████
                     on   10.10×  ██████████

dynamic_attributes   off  13.09×  █████████████
                     on   20.25×  ████████████████████

interpolation        off  13.80×  ██████████████
                     on   24.15×  ████████████████████████

multiline            off   8.96×  █████████
                     on   16.57×  █████████████████

static               off  10.13×  ██████████
                     on   16.18×  ████████████████

typical              off   3.17×  ███
                     on    5.76×  ██████

whitespace           off   7.51×  ████████
                     on   14.40×  ██████████████
```

<details>
<summary>Operations per second</summary>

| Template | Slim off | Slimi off | Ratio | Slim on | Slimi on | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| attributes | 8,409 | 68,943 | 8.20× | 8,956 | 137,133 | 15.31× |
| control_flow | 7,853 | 45,218 | 5.76× | 8,993 | 90,799 | 10.10× |
| dynamic_attributes | 8,487 | 111,090 | 13.09× | 9,486 | 192,097 | 20.25× |
| interpolation | 7,572 | 104,470 | 13.80× | 8,409 | 203,054 | 24.15× |
| multiline | 7,666 | 68,674 | 8.96× | 8,353 | 138,437 | 16.57× |
| static | 8,346 | 84,570 | 10.13× | 9,132 | 147,741 | 16.18× |
| typical | 6,776 | 21,450 | 3.17× | 7,826 | 45,105 | 5.76× |
| whitespace | 7,850 | 58,982 | 7.51× | 8,721 | 125,560 | 14.40× |

</details>

## Compile

Compilation includes parsing the template and generating Ruby source. At f7e7acd, the benchmark called `Slimi::Engine.new.call(source)`. The current v1 API uses `Slimi.compile(source)` instead.

```text
Throughput (higher is faster)

Template             YJIT  Ratio
Slim                       1.00×  █

attributes           off  12.17×  ████████████
                     on   22.44×  ██████████████████████

control_flow         off   9.77×  ██████████
                     on   17.94×  ██████████████████

dynamic_attributes   off  17.29×  █████████████████
                     on   33.03×  █████████████████████████████████

interpolation        off  17.17×  █████████████████
                     on   35.06×  ███████████████████████████████████

multiline            off  12.19×  ████████████
                     on   26.50×  ███████████████████████████

static               off  12.91×  █████████████
                     on   25.54×  ██████████████████████████

typical              off   7.47×  ███████
                     on   14.23×  ██████████████

whitespace           off  10.96×  ███████████
                     on   22.22×  ██████████████████████
```

<details>
<summary>Operations per second</summary>

| Template | Slim off | Slimi off | Ratio | Slim on | Slimi on | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| attributes | 1,848 | 22,494 | 12.17× | 2,626 | 58,919 | 22.44× |
| control_flow | 1,829 | 17,880 | 9.77× | 2,514 | 45,113 | 17.94× |
| dynamic_attributes | 2,080 | 35,958 | 17.29× | 3,097 | 102,284 | 33.03× |
| interpolation | 1,944 | 33,392 | 17.17× | 2,595 | 90,993 | 35.06× |
| multiline | 1,749 | 21,325 | 12.19× | 2,306 | 61,105 | 26.50× |
| static | 2,181 | 28,160 | 12.91× | 3,145 | 80,316 | 25.54× |
| typical | 1,316 | 9,837 | 7.47× | 1,706 | 24,272 | 14.23× |
| whitespace | 1,859 | 20,387 | 10.96× | 2,564 | 56,967 | 22.22× |

</details>

## Render

Each iteration calls a method built from the generated Ruby, passing the same locals and producing HTML. This excludes compilation, data preparation and framework overhead.

```text
Throughput (higher is faster)

Template             YJIT  Ratio
Slim                       1.00×  ██████████████████

attributes           off   1.29×  ███████████████████████
                     on    1.17×  █████████████████████

control_flow         off   1.12×  ████████████████████
                     on    1.06×  ███████████████████

dynamic_attributes   off   1.31×  ████████████████████████
                     on    1.40×  █████████████████████████

interpolation        off   1.18×  █████████████████████
                     on    1.09×  ████████████████████

multiline            off   1.35×  ████████████████████████
                     on    1.27×  ███████████████████████

static               off   1.38×  █████████████████████████
                     on    1.49×  ███████████████████████████

typical              off   1.15×  █████████████████████
                     on    1.28×  ███████████████████████

whitespace           off   1.26×  ███████████████████████
                     on    1.22×  ██████████████████████
```

<details>
<summary>Operations per second</summary>

| Template | Slim off | Slimi off | Ratio | Slim on | Slimi on | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| attributes | 2,010,050 | 2,593,361 | 1.29× | 2,587,992 | 3,027,551 | 1.17× |
| control_flow | 1,742,464 | 1,946,283 | 1.12× | 2,508,781 | 2,659,574 | 1.06× |
| dynamic_attributes | 294,672 | 385,773 | 1.31× | 376,875 | 528,095 | 1.40× |
| interpolation | 2,455,193 | 2,886,836 | 1.18× | 3,161,555 | 3,447,087 | 1.09× |
| multiline | 1,954,270 | 2,647,604 | 1.35× | 2,562,788 | 3,243,594 | 1.27× |
| static | 8,410,429 | 11,600,928 | 1.38× | 10,111,223 | 15,082,956 | 1.49× |
| typical | 550,812 | 634,719 | 1.15× | 609,496 | 781,189 | 1.28× |
| whitespace | 3,235,199 | 4,088,307 | 1.26× | 4,122,012 | 5,037,783 | 1.22× |

</details>

## Method

- Intel Core i9-14900K, Ubuntu 22.04.4 on WSL2 (x86-64). All runs used logical CPU 2. Templates and gems were on the Linux filesystem.
- Ruby 4.1.0 (149c31e378) built with GCC 11.4.0 and Rust 1.92.0, YJIT available and ZJIT disabled.
- Bundler 4.1.4 with the [benchmark lockfile](https://github.com/r7kamura/slimi/blob/f7e7acdb1224330d21f36284ee02320be690724e/benchmark/Gemfile.lock), Temple 0.10.7, Thor 1.5.0 and Tilt 2.10.0.

Temple used Ripper for Ruby expressions. The benchmark bundle does not include the Prism gem, so Temple issues a warning when it tries to load Prism on Ruby 4.1.

The [archived measurements](https://github.com/r7kamura/slimi/blob/92be5d550c3681e4f010c25b1c4995bcb12ebda7/benchmark/performance.tsv) include an earlier Slimi revision. The [runner](https://github.com/r7kamura/slimi/blob/f7e7acdb1224330d21f36284ee02320be690724e/benchmark/run.rb) started a fresh process for each engine in this order.

- `slim` was Slim 5.2.2.
- `baseline` was Slimi at [50b82e9](https://github.com/r7kamura/slimi/tree/50b82e92815c9f44f26e60c6c6c99d4ff70744ef).
- `current` was Slimi at f7e7acd. Both Slimi revisions reported version 0.11.0.

All three engines produced byte-identical HTML for every template with YJIT off and on.

For each template and operation, the [benchmark](https://github.com/r7kamura/slimi/blob/f7e7acdb1224330d21f36284ee02320be690724e/benchmark/measure.rb) ran one warm-up batch and five timed batches per process. Each batch included 500 parses, 100 compilations or 50,000 renders. Timing used a monotonic clock with GC enabled and included loop and call overhead.

For each run, we took the median time per call across the five timed batches. We converted the median of the five runs to operations per second. Ratios use unrounded rates.

The smallest lead over Slim was 1.06× for [control flow](https://github.com/r7kamura/slimi/blob/f7e7acdb1224330d21f36284ee02320be690724e/benchmark/templates/control_flow.slim) rendering with YJIT enabled. The timing ranges overlap, so the order can vary between runs.

## Reproduce the results at f7e7acd

To repeat the comparison, use an idle Linux machine with Ruby 4.1.0 and YJIT support. Replace CPU 2 with an available logical CPU if needed. The runner checks out the earlier revision in a detached worktree and compares HTML on every run. Child processes inherit the YJIT setting through `RUBYOPT`.

```sh
set -e
git clone https://github.com/r7kamura/slimi.git
cd slimi
git checkout --detach f7e7acdb1224330d21f36284ee02320be690724e
export BUNDLE_GEMFILE="$PWD/benchmark/Gemfile"
export BUNDLE_FROZEN=true BUNDLE_VERSION=system
bundle install
for round in check 1 2 3 4 5; do
  for mode in disable enable; do
    options=
    if [ "$round" = check ]; then options=--check; fi
    RUBYOPT=--$mode-yjit taskset -c 2 bundle exec ruby benchmark/run.rb $options > "$round-$mode.txt"
  done
done
```
