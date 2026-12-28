# Performance

We compared three engines on [eight templates](../benchmark/templates). Both Slimi revisions report version 0.11.0, so the commit identifies the implementation.

- Slim 5.2.2
- Previous Slimi at [50b82e9](https://github.com/r7kamura/slimi/tree/50b82e92815c9f44f26e60c6c6c99d4ff70744ef)
- Current Slimi at [8dfdae8](https://github.com/r7kamura/slimi/tree/8dfdae88f15c9c5354638d007cfdb930e1baa741)

All three produced byte-identical HTML for each input with YJIT off and on.

On the [three-post index](../benchmark/templates/typical.slim) with YJIT enabled, current Slimi compiled 15.71 times as many templates per second as Slim. Once compiled, the same template rendered at 1.21 times Slim's throughput. The render comparison is the more relevant one for applications that cache compiled templates.

Current Slimi had lower median times than both alternatives in all 48 comparisons. The smallest gain over Slim was rendering [control flow](../benchmark/templates/control_flow.slim) with YJIT enabled (1.06 times the throughput). The ranges overlapped. With YJIT disabled, Slimi was slower on this template in the third run, taking 0.5584 microseconds per render against Slim's 0.5499.

Each chart divides Slim's median time by current Slimi's median time with the same YJIT setting. Slim is the baseline at 1.00 times throughput. Each chart has its own scale. Expand the tables for timings across all three engines.

## Parse

Slim and previous Slimi call `Parser.new.call(source)`. Current Slimi calls `Slimi.parse(source)`, which returns a typed tree with source locations and diagnostics. Each batch parses the same source 500 times.

```text
Throughput (higher is faster)

Template             YJIT  Slimi vs Slim
Slim                       █▏                           1.00×

attributes           off   █████████▋                   8.67×
                     on    ████████████████▊            15.09×

control_flow         off   ██████▎                      5.64×
                     on    ███████████▉                 10.73×

dynamic_attributes   off   █████████████▍               12.09×
                     on    ██████████████████████▋      20.39×

interpolation        off   ███████████████▏             13.59×
                     on    ████████████████████████████ 25.26×

multiline            off   █████████▊                   8.76×
                     on    ███████████████████          17.12×

static               off   ██████████▌                  9.44×
                     on    █████████████████▉           16.09×

typical              off   ███▌                         3.12×
                     on    ██████▌                      5.92×

whitespace           off   ███████▉                     7.14×
                     on    ███████████████▊             14.23×
```

<details>
<summary>Microseconds per call, median (min–max) across five runs</summary>

| Template | YJIT | Slim | Previous Slimi | Current Slimi |
|---|---|---:|---:|---:|
| attributes | off | 122.754 (118.306–126.283) | 120.956 (118.827–122.917) | 14.151 (13.742–14.398) |
| attributes | on | 113.059 (106.308–118.450) | 111.486 (108.784–113.590) | 7.491 (7.002–7.593) |
| control_flow | off | 124.890 (120.281–130.239) | 128.005 (127.172–143.485) | 22.129 (21.717–22.505) |
| control_flow | on | 109.872 (108.993–114.928) | 115.439 (108.811–116.866) | 10.236 (10.140–10.859) |
| dynamic_attributes | off | 112.927 (111.052–119.165) | 116.246 (111.851–118.300) | 9.341 (8.921–9.679) |
| dynamic_attributes | on | 108.538 (100.799–109.107) | 105.520 (103.269–111.716) | 5.323 (4.899–5.567) |
| interpolation | off | 133.010 (126.888–137.214) | 132.810 (127.569–135.782) | 9.786 (9.703–10.842) |
| interpolation | on | 123.626 (121.584–127.279) | 120.767 (114.052–125.149) | 4.894 (4.803–5.448) |
| multiline | off | 131.884 (131.225–135.445) | 132.978 (130.317–135.177) | 15.058 (14.327–15.781) |
| multiline | on | 119.401 (117.815–126.501) | 121.915 (117.713–126.943) | 6.974 (6.573–7.291) |
| static | off | 121.220 (118.009–126.097) | 123.835 (122.425–126.039) | 12.847 (12.758–13.266) |
| static | on | 108.306 (103.583–113.087) | 108.544 (105.349–109.851) | 6.732 (6.373–7.780) |
| typical | off | 147.671 (143.013–151.862) | 146.871 (145.314–149.880) | 47.295 (46.161–48.761) |
| typical | on | 127.664 (121.920–134.561) | 124.860 (122.805–129.874) | 21.570 (20.700–24.174) |
| whitespace | off | 127.916 (123.064–131.251) | 125.126 (122.714–131.775) | 17.919 (17.654–18.669) |
| whitespace | on | 112.902 (107.703–117.514) | 111.886 (111.330–115.823) | 7.934 (7.596–8.226) |

</details>

## Compile

Each batch calls `Engine.new.call(source)` 100 times. This includes parsing and generating Ruby source. Parse and compile times overlap.

```text
Throughput (higher is faster)

Template             YJIT  Slimi vs Slim
Slim                       ▋                            1.00×

attributes           off   ████████▋                    13.33×
                     on    █████████████████            26.21×

control_flow         off   ███████▏                     10.95×
                     on    ████████████▊                19.68×

dynamic_attributes   off   ████████████▊                19.69×
                     on    ███████████████████████████▊ 42.87×

interpolation        off   ████████████▎                18.84×
                     on    ████████████████████████████ 43.18×

multiline            off   ████████▉                    13.71×
                     on    ███████████████████▉         30.72×

static               off   █████████▏                   13.98×
                     on    ███████████████████▏         29.57×

typical              off   █████▎                       8.07×
                     on    ██████████▏                  15.71×

whitespace           off   ███████▊                     11.86×
                     on    ██████████████████           27.76×
```

<details>
<summary>Microseconds per call, median (min–max) across five runs</summary>

| Template | YJIT | Slim | Previous Slimi | Current Slimi |
|---|---|---:|---:|---:|
| attributes | off | 521.766 (510.475–540.103) | 500.349 (493.270–539.402) | 39.132 (37.292–40.152) |
| attributes | on | 406.919 (391.274–418.744) | 379.804 (353.081–382.482) | 15.525 (14.915–21.192) |
| control_flow | off | 550.136 (511.815–572.605) | 552.719 (525.187–579.095) | 50.239 (46.724–51.801) |
| control_flow | on | 381.369 (370.641–396.904) | 392.982 (375.836–404.073) | 19.381 (16.547–19.809) |
| dynamic_attributes | off | 455.914 (446.868–483.731) | 471.089 (443.649–507.155) | 23.151 (23.089–24.541) |
| dynamic_attributes | on | 343.353 (326.194–351.019) | 322.458 (314.913–333.996) | 8.009 (7.828–8.782) |
| interpolation | off | 517.140 (508.885–532.982) | 490.146 (487.942–505.079) | 27.454 (25.256–30.861) |
| interpolation | on | 380.498 (375.310–418.003) | 336.836 (334.457–363.807) | 8.813 (8.353–9.190) |
| multiline | off | 565.840 (557.226–597.334) | 543.768 (532.239–559.675) | 41.272 (39.999–43.169) |
| multiline | on | 438.146 (396.563–470.197) | 411.821 (387.748–417.211) | 14.264 (14.092–15.698) |
| static | off | 450.661 (444.822–470.859) | 490.617 (470.030–494.688) | 32.225 (31.741–33.221) |
| static | on | 311.973 (300.582–332.712) | 343.628 (331.917–345.881) | 10.549 (10.134–10.685) |
| typical | off | 761.379 (751.784–822.207) | 706.044 (691.365–732.915) | 94.357 (91.564–100.138) |
| typical | on | 569.345 (563.663–603.812) | 518.281 (491.362–531.382) | 36.247 (34.955–38.505) |
| whitespace | off | 527.858 (515.559–556.525) | 538.926 (531.474–576.330) | 44.492 (42.385–47.011) |
| whitespace | on | 400.797 (380.331–442.316) | 378.862 (367.893–385.594) | 14.438 (13.652–14.967) |

</details>

## Render

Each batch calls a method built from the generated Ruby 50,000 times. This includes passing the same locals and producing HTML. It excludes compilation, data preparation and framework overhead.

```text
Throughput (higher is faster)

Template             YJIT  Slimi vs Slim
Slim                       █████████████████▍           1.00×

attributes           off   █████████████████████▉       1.25×
                     on    ██████████████████████▏      1.27×

control_flow         off   ███████████████████▎         1.11×
                     on    ██████████████████▌          1.06×

dynamic_attributes   off   ██████████████████████▉      1.31×
                     on    ██████████████████████████▉  1.55×

interpolation        off   ████████████████████▍        1.17×
                     on    ██████████████████▊          1.08×

multiline            off   ██████████████████████▌      1.29×
                     on    ██████████████████████▏      1.27×

static               off   █████████████████████████▎   1.45×
                     on    ████████████████████████████ 1.61×

typical              off   ████████████████████▊        1.19×
                     on    █████████████████████▏       1.21×

whitespace           off   ██████████████████████       1.27×
                     on    ███████████████████████▏     1.33×
```

<details>
<summary>Microseconds per call, median (min–max) across five runs</summary>

| Template | YJIT | Slim | Previous Slimi | Current Slimi |
|---|---|---:|---:|---:|
| attributes | off | 0.489 (0.476–0.496) | 0.494 (0.471–0.509) | 0.390 (0.365–0.414) |
| attributes | on | 0.410 (0.394–0.427) | 0.410 (0.390–0.438) | 0.322 (0.317–0.339) |
| control_flow | off | 0.569 (0.550–0.583) | 0.570 (0.539–0.602) | 0.514 (0.486–0.558) |
| control_flow | on | 0.397 (0.380–0.428) | 0.400 (0.380–0.418) | 0.373 (0.363–0.381) |
| dynamic_attributes | off | 3.324 (3.259–3.498) | 3.116 (2.959–3.257) | 2.528 (2.502–2.608) |
| dynamic_attributes | on | 2.763 (2.680–2.802) | 2.313 (2.248–2.502) | 1.785 (1.764–1.882) |
| interpolation | off | 0.407 (0.391–0.432) | 0.412 (0.410–0.431) | 0.348 (0.333–0.368) |
| interpolation | on | 0.311 (0.310–0.327) | 0.317 (0.303–0.334) | 0.289 (0.279–0.304) |
| multiline | off | 0.495 (0.487–0.521) | 0.482 (0.474–0.509) | 0.383 (0.354–0.399) |
| multiline | on | 0.394 (0.363–0.432) | 0.388 (0.370–0.402) | 0.309 (0.296–0.327) |
| static | off | 0.119 (0.115–0.124) | 0.119 (0.110–0.122) | 0.082 (0.081–0.086) |
| static | on | 0.102 (0.093–0.110) | 0.099 (0.097–0.105) | 0.063 (0.061–0.068) |
| typical | off | 1.839 (1.804–1.890) | 1.835 (1.823–1.910) | 1.546 (1.488–1.631) |
| typical | on | 1.571 (1.551–1.698) | 1.641 (1.566–1.706) | 1.296 (1.236–1.313) |
| whitespace | off | 0.313 (0.305–0.322) | 0.314 (0.309–0.332) | 0.247 (0.232–0.260) |
| whitespace | on | 0.255 (0.227–0.265) | 0.233 (0.222–0.246) | 0.192 (0.189–0.197) |

</details>

## Measurement

- Intel Core i9-14900K, Ubuntu 22.04.4 on WSL2 (x86-64). All runs used logical CPU 2. Templates and gems were on the Linux filesystem.
- Ruby 4.1.0 (149c31e378) built with GCC 11.4.0 and Rust 1.92.0, YJIT available and ZJIT disabled.
- Bundler 4.1.4 with the [benchmark lockfile](../benchmark/Gemfile.lock), Temple 0.10.7, Thor 1.5.0 and Tilt 2.10.0.

Temple used Ripper for Ruby expressions. The benchmark bundle does not include the Prism gem, so Temple issues a warning when it tries to load Prism on Ruby 4.1.

Each run starts a fresh process for each engine in the order shown above. Each operation gets one warm-up batch and five timed batches per input. The [harness](../benchmark/measure.rb) uses a monotonic clock with GC enabled. Loop and call overhead count toward elapsed time.

For each run, take the median of the five batch averages in microseconds per call. The tables show the median and full range of those five run medians. Lower times are faster. Small differences with overlapping ranges may vary across runs.

## Reproduce

Use a full clone on an idle Linux machine with Ruby 4.1.0 and YJIT support. Pick an available logical CPU. The [runner](../benchmark/run.rb) checks out the previous revision in a detached worktree and checks HTML on every run. Set `RUBYOPT` so the child processes inherit the same YJIT setting.

```sh
set -e
git clone https://github.com/r7kamura/slimi.git
cd slimi
git checkout --detach 8dfdae88f15c9c5354638d007cfdb930e1baa741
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
