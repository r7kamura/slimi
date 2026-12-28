# Performance

We compared three engines on [eight templates](../benchmark/templates). Both Slimi revisions report version 0.11.0, so the commit identifies the implementation.

- Slim 5.2.2
- Previous Slimi at [50b82e9](https://github.com/r7kamura/slimi/tree/50b82e92815c9f44f26e60c6c6c99d4ff70744ef)
- Current Slimi at [f7e7acd](https://github.com/r7kamura/slimi/tree/f7e7acdb1224330d21f36284ee02320be690724e)

Here, `current` refers to the benchmark revision above. The [compatibility comparison](slim_specification.md#compatibility-with-slim) uses a later revision with independent exception classes.

All three produced byte-identical HTML for each input with YJIT off and on.

On the [three-post index](../benchmark/templates/typical.slim) with YJIT enabled, current Slimi parsed at 5.76 times Slim's throughput and compiled at 14.23 times its throughput. For applications that cache compiled templates, the relevant figure is 1.28 times the throughput for repeated rendering.

Current Slimi had lower median times than both alternatives in all 48 combinations of template, operation and YJIT setting. The smallest lead over Slim was 1.06 times the throughput for [control flow](../benchmark/templates/control_flow.slim) rendering with YJIT enabled. The ranges overlap, so the order can vary between runs.

Each chart divides Slim's median time by current Slimi's median time with the same YJIT setting. Slim is the baseline at 1.00 times throughput. Each chart has its own scale. Expand the tables for timings across all three engines.

## Parse

Slim and previous Slimi call `Parser.new.call(source)`. Current Slimi calls `Slimi.parse(source)`, which returns a typed tree with source locations and diagnostics. Each batch parses the same source 500 times.

```text
Throughput (higher is faster)

Template             YJIT  Slimi vs Slim
Slim                       █▏                           1.00×

attributes           off   █████████▌                   8.20×
                     on    █████████████████▊           15.31×

control_flow         off   ██████▋                      5.76×
                     on    ███████████▊                 10.10×

dynamic_attributes   off   ███████████████▏             13.09×
                     on    ███████████████████████▌     20.25×

interpolation        off   ████████████████             13.80×
                     on    ████████████████████████████ 24.15×

multiline            off   ██████████▍                  8.96×
                     on    ███████████████████▎         16.57×

static               off   ███████████▊                 10.13×
                     on    ██████████████████▊          16.18×

typical              off   ███▋                         3.17×
                     on    ██████▋                      5.76×

whitespace           off   ████████▊                    7.51×
                     on    ████████████████▊            14.40×
```

<details>
<summary>Microseconds per call, median (min–max) across five runs</summary>

| Template | YJIT | Slim | Previous Slimi | Current Slimi |
|---|---|---:|---:|---:|
| attributes | off | 118.914 (113.631–126.623) | 121.108 (119.694–124.164) | 14.505 (13.702–16.806) |
| attributes | on | 111.652 (105.540–116.922) | 109.522 (108.358–112.700) | 7.292 (6.912–7.548) |
| control_flow | off | 127.340 (120.020–130.461) | 130.419 (126.499–134.316) | 22.115 (21.414–22.348) |
| control_flow | on | 111.202 (110.847–116.018) | 112.350 (108.740–114.006) | 11.013 (10.581–11.191) |
| dynamic_attributes | off | 117.826 (113.391–120.064) | 115.219 (111.008–118.336) | 9.002 (8.387–9.311) |
| dynamic_attributes | on | 105.421 (100.329–112.684) | 106.374 (99.884–106.957) | 5.206 (5.153–5.327) |
| interpolation | off | 132.068 (126.987–135.327) | 128.932 (128.444–133.992) | 9.572 (9.322–9.941) |
| interpolation | on | 118.925 (116.758–124.099) | 120.495 (115.287–127.377) | 4.925 (4.862–5.775) |
| multiline | off | 130.441 (127.566–133.941) | 136.292 (133.474–142.577) | 14.562 (14.150–14.964) |
| multiline | on | 119.721 (117.355–122.497) | 120.297 (118.840–127.028) | 7.223 (6.622–7.516) |
| static | off | 119.824 (114.375–122.591) | 122.755 (118.421–125.976) | 11.825 (11.542–13.781) |
| static | on | 109.507 (103.288–113.752) | 111.308 (107.038–112.031) | 6.769 (6.670–6.964) |
| typical | off | 147.574 (140.237–149.308) | 148.675 (145.589–156.856) | 46.621 (43.653–47.625) |
| typical | on | 127.783 (125.452–130.668) | 124.872 (119.890–129.529) | 22.171 (20.555–22.997) |
| whitespace | off | 127.396 (122.789–127.931) | 125.704 (120.779–128.465) | 16.954 (16.177–17.746) |
| whitespace | on | 114.666 (111.519–120.240) | 108.790 (107.689–112.792) | 7.964 (7.919–8.123) |

</details>

## Compile

The recorded runs called `Engine.new.call(source)` 100 times per batch. The harness now uses `Slimi.compile(source)` when available. This includes parsing and generating Ruby source. Parse and compile times overlap.

```text
Throughput (higher is faster)

Template             YJIT  Slimi vs Slim
Slim                       ▊                            1.00×

attributes           off   █████████▊                   12.17×
                     on    █████████████████▉           22.44×

control_flow         off   ███████▊                     9.77×
                     on    ██████████████▍              17.94×

dynamic_attributes   off   █████████████▊               17.29×
                     on    ██████████████████████████▍  33.03×

interpolation        off   █████████████▊               17.17×
                     on    ████████████████████████████ 35.06×

multiline            off   █████████▊                   12.19×
                     on    █████████████████████▏       26.50×

static               off   ██████████▎                  12.91×
                     on    ████████████████████▍        25.54×

typical              off   ██████                       7.47×
                     on    ███████████▍                 14.23×

whitespace           off   ████████▊                    10.96×
                     on    █████████████████▊           22.22×
```

<details>
<summary>Microseconds per call, median (min–max) across five runs</summary>

| Template | YJIT | Slim | Previous Slimi | Current Slimi |
|---|---|---:|---:|---:|
| attributes | off | 541.195 (519.293–561.332) | 536.441 (504.702–541.749) | 44.457 (41.961–47.098) |
| attributes | on | 380.825 (377.768–400.343) | 359.859 (352.143–370.731) | 16.972 (16.712–19.016) |
| control_flow | off | 546.669 (512.829–573.669) | 553.933 (523.516–568.282) | 55.930 (54.028–58.053) |
| control_flow | on | 397.717 (375.902–409.237) | 386.135 (374.834–396.764) | 22.167 (21.052–22.922) |
| dynamic_attributes | off | 480.870 (458.424–490.751) | 474.071 (458.889–479.304) | 27.810 (26.666–28.319) |
| dynamic_attributes | on | 322.934 (314.327–346.348) | 316.100 (305.729–327.192) | 9.777 (9.125–10.026) |
| interpolation | off | 514.309 (496.334–523.465) | 504.823 (493.275–513.280) | 29.947 (28.512–35.199) |
| interpolation | on | 385.325 (381.224–391.910) | 349.455 (345.889–371.746) | 10.990 (10.039–15.664) |
| multiline | off | 571.776 (566.467–584.417) | 574.112 (553.075–592.083) | 46.893 (43.532–47.780) |
| multiline | on | 433.733 (398.321–448.996) | 411.175 (381.544–432.204) | 16.365 (15.444–16.646) |
| static | off | 458.474 (433.662–468.838) | 494.725 (491.562–506.267) | 35.511 (35.406–36.526) |
| static | on | 317.966 (301.786–336.344) | 342.574 (324.847–347.061) | 12.451 (11.992–14.694) |
| typical | off | 759.590 (733.820–802.003) | 714.244 (690.108–737.538) | 101.656 (100.091–108.350) |
| typical | on | 586.157 (555.083–595.709) | 517.718 (484.666–523.947) | 41.199 (39.316–42.830) |
| whitespace | off | 537.792 (534.710–558.230) | 546.513 (525.229–563.059) | 49.050 (48.203–51.166) |
| whitespace | on | 390.007 (377.851–409.836) | 371.325 (370.097–400.740) | 17.554 (17.057–19.508) |

</details>

## Render

Each batch calls a method built from the generated Ruby 50,000 times. This includes passing the same locals and producing HTML. It excludes compilation, data preparation and framework overhead.

```text
Throughput (higher is faster)

Template             YJIT  Slimi vs Slim
Slim                       ██████████████████▊          1.00×

attributes           off   ████████████████████████▎    1.29×
                     on    ██████████████████████       1.17×

control_flow         off   █████████████████████        1.12×
                     on    ███████████████████▉         1.06×

dynamic_attributes   off   ████████████████████████▋    1.31×
                     on    ██████████████████████████▎  1.40×

interpolation        off   ██████████████████████▏      1.18×
                     on    ████████████████████▌        1.09×

multiline            off   █████████████████████████▍   1.35×
                     on    ███████████████████████▊     1.27×

static               off   █████████████████████████▉   1.38×
                     on    ████████████████████████████ 1.49×

typical              off   █████████████████████▋       1.15×
                     on    ████████████████████████     1.28×

whitespace           off   ███████████████████████▊     1.26×
                     on    ███████████████████████      1.22×
```

<details>
<summary>Microseconds per call, median (min–max) across five runs</summary>

| Template | YJIT | Slim | Previous Slimi | Current Slimi |
|---|---|---:|---:|---:|
| attributes | off | 0.497 (0.479–0.527) | 0.513 (0.484–0.524) | 0.386 (0.378–0.412) |
| attributes | on | 0.386 (0.378–0.429) | 0.407 (0.380–0.412) | 0.330 (0.315–0.332) |
| control_flow | off | 0.574 (0.546–0.605) | 0.567 (0.544–0.582) | 0.514 (0.495–0.529) |
| control_flow | on | 0.399 (0.378–0.403) | 0.386 (0.368–0.419) | 0.376 (0.361–0.380) |
| dynamic_attributes | off | 3.394 (3.325–3.431) | 3.101 (3.029–3.131) | 2.592 (2.525–2.670) |
| dynamic_attributes | on | 2.653 (2.567–2.761) | 2.286 (2.250–2.364) | 1.894 (1.832–1.913) |
| interpolation | off | 0.407 (0.393–0.415) | 0.415 (0.401–0.427) | 0.346 (0.335–0.349) |
| interpolation | on | 0.316 (0.295–0.348) | 0.314 (0.303–0.327) | 0.290 (0.282–0.297) |
| multiline | off | 0.512 (0.493–0.521) | 0.516 (0.511–0.535) | 0.378 (0.360–0.404) |
| multiline | on | 0.390 (0.363–0.412) | 0.390 (0.372–0.398) | 0.308 (0.295–0.326) |
| static | off | 0.119 (0.111–0.123) | 0.119 (0.111–0.131) | 0.086 (0.085–0.090) |
| static | on | 0.099 (0.096–0.111) | 0.099 (0.095–0.109) | 0.066 (0.065–0.069) |
| typical | off | 1.815 (1.759–1.886) | 1.828 (1.817–1.871) | 1.575 (1.533–1.666) |
| typical | on | 1.641 (1.590–1.703) | 1.603 (1.563–1.645) | 1.280 (1.242–1.320) |
| whitespace | off | 0.309 (0.299–0.329) | 0.314 (0.306–0.321) | 0.245 (0.236–0.254) |
| whitespace | on | 0.243 (0.234–0.263) | 0.247 (0.221–0.255) | 0.199 (0.193–0.207) |

</details>

## Measurement

- Intel Core i9-14900K, Ubuntu 22.04.4 on WSL2 (x86-64). All runs used logical CPU 2. Templates and gems were on the Linux filesystem.
- Ruby 4.1.0 (149c31e378) built with GCC 11.4.0 and Rust 1.92.0, YJIT available and ZJIT disabled.
- Bundler 4.1.4 with the [benchmark lockfile](../benchmark/Gemfile.lock), Temple 0.10.7, Thor 1.5.0 and Tilt 2.10.0.

Temple used Ripper for Ruby expressions. The benchmark bundle does not include the Prism gem, so Temple issues a warning when it tries to load Prism on Ruby 4.1.

Each run starts a fresh process for each engine in the order shown above. Each operation gets one warm-up batch and five timed batches per input. The [harness](../benchmark/measure.rb) uses a monotonic clock with GC enabled. Loop and call overhead count toward elapsed time.

The [raw runner results](../benchmark/performance.tsv) contain 720 rows. Each row records the median, minimum and maximum batch times per call and median object allocations per call. The engine labels `slim`, `baseline` and `current` follow the order above. Both YJIT settings passed the eight HTML checks before timing began.

For each run, take the median of the five batch averages in microseconds per call. The tables show the median and full range of those five run medians. Lower times are faster. Small differences with overlapping ranges may vary across runs.

## Reproduce

Use a full clone on an idle Linux machine with Ruby 4.1.0 and YJIT support. Pick an available logical CPU. The [runner](../benchmark/run.rb) checks out the previous revision in a detached worktree and checks HTML on every run. Set `RUBYOPT` so the child processes inherit the same YJIT setting.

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
