# Performance

These benchmarks compare Slimi 1.0.0 with Slim 5.2.2 on eight [sample templates](https://github.com/r7kamura/slimi/tree/11ab39a212320fd64402686da27e4f265bd33b3f/benchmark/templates).

Each bar shows Slimi's throughput relative to Slim (1.00×) with the same YJIT setting for both engines. Each chart has its own scale. Expand the tables for operations per second.

On the [three-post index](https://github.com/r7kamura/slimi/blob/11ab39a212320fd64402686da27e4f265bd33b3f/benchmark/templates/typical.slim) with YJIT enabled, Slimi compiled 11.94 times as many templates per second as Slim. When reusing compiled code, Slimi rendered 1.47 times as many pages per second. The render benchmark excludes Rails request handling.

## Parse

Each iteration creates a parser and builds a syntax tree. Before timing, the script checks that both parsers accept the template.

```text
Throughput (higher is faster)

Template            YJIT Ratio
Slim                      1.00×  ██

attributes          off   5.57×  ██████████
                    on   10.34×  ███████████████████

control_flow        off   4.92×  █████████
                    on    8.36×  ███████████████

dynamic_attributes  off   6.34×  ███████████
                    on   10.66×  ███████████████████

interpolation       off   9.32×  █████████████████
                    on   15.70×  ████████████████████████████

multiline           off   6.21×  ███████████
                    on   11.31×  ████████████████████

static              off   8.16×  ███████████████
                    on   13.86×  █████████████████████████

typical             off   2.62×  █████
                    on    4.60×  ████████

whitespace          off   5.22×  █████████
                    on   10.67×  ███████████████████
```

<details>
<summary>Operations per second</summary>

| Template | Slim off | Slimi off | Ratio | Slim on | Slimi on | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| attributes | 8,193 | 45,595 | 5.57× | 9,156 | 94,678 | 10.34× |
| control_flow | 7,778 | 38,261 | 4.92× | 8,817 | 73,749 | 8.36× |
| dynamic_attributes | 8,352 | 52,952 | 6.34× | 9,097 | 96,937 | 10.66× |
| interpolation | 7,606 | 70,899 | 9.32× | 8,162 | 128,127 | 15.70× |
| multiline | 7,277 | 45,191 | 6.21× | 7,921 | 89,593 | 11.31× |
| static | 8,607 | 70,267 | 8.16× | 8,845 | 122,569 | 13.86× |
| typical | 6,528 | 17,110 | 2.62× | 7,209 | 33,196 | 4.60× |
| whitespace | 8,184 | 42,734 | 5.22× | 8,697 | 92,826 | 10.67× |

</details>

## Compile

Each iteration converts Slim source to Ruby code. Both engines initialize a compiler and parse the template on every call.

```text
Throughput (higher is faster)

Template            YJIT Ratio
Slim                      1.00×  █

attributes          off  10.90×  ███████████
                    on   20.40×  █████████████████████

control_flow        off   9.85×  ██████████
                    on   16.92×  █████████████████

dynamic_attributes  off  12.28×  █████████████
                    on   21.68×  ██████████████████████

interpolation       off  15.28×  ████████████████
                    on   27.21×  ████████████████████████████

multiline           off  10.86×  ███████████
                    on   20.09×  █████████████████████

static              off  12.55×  █████████████
                    on   24.39×  █████████████████████████

typical             off   6.97×  ███████
                    on   11.94×  ████████████

whitespace          off  10.15×  ███████████
                    on   19.65×  ████████████████████
```

<details>
<summary>Operations per second</summary>

| Template | Slim off | Slimi off | Ratio | Slim on | Slimi on | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| attributes | 1,624 | 17,706 | 10.90× | 2,178 | 44,429 | 20.40× |
| control_flow | 1,652 | 16,272 | 9.85× | 2,284 | 38,649 | 16.92× |
| dynamic_attributes | 1,868 | 22,946 | 12.28× | 2,524 | 54,718 | 21.68× |
| interpolation | 1,793 | 27,387 | 15.28× | 2,385 | 64,894 | 27.21× |
| multiline | 1,620 | 17,584 | 10.86× | 2,151 | 43,220 | 20.09× |
| static | 2,124 | 26,663 | 12.55× | 3,061 | 74,661 | 24.39× |
| typical | 1,189 | 8,283 | 6.97× | 1,535 | 18,338 | 11.94× |
| whitespace | 1,692 | 17,169 | 10.15× | 2,337 | 45,924 | 19.65× |

</details>

## Render

The script compiles each template once and checks that both engines produce byte-identical HTML. It then times repeated calls to the compiled methods, including any sample data the template creates.

```text
Throughput (higher is faster)

Template            YJIT Ratio
Slim                      1.00×  ████████████

attributes          off   1.20×  ███████████████
                    on    1.19×  ██████████████

control_flow        off   1.08×  █████████████
                    on    1.00×  ████████████

dynamic_attributes  off   1.27×  ███████████████
                    on    1.38×  █████████████████

interpolation       off   1.12×  ██████████████
                    on    1.03×  ████████████

multiline           off   1.23×  ███████████████
                    on    1.19×  ██████████████

static              off   1.29×  ████████████████
                    on    1.22×  ███████████████

typical             off   1.30×  ████████████████
                    on    1.47×  ██████████████████

whitespace          off   1.17×  ██████████████
                    on    1.04×  █████████████
```

<details>
<summary>Operations per second</summary>

| Template | Slim off | Slimi off | Ratio | Slim on | Slimi on | Ratio |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| attributes | 1,664,571 | 2,005,583 | 1.20× | 2,278,982 | 2,704,580 | 1.19× |
| control_flow | 1,313,997 | 1,416,605 | 1.08× | 2,035,296 | 2,041,626 | 1.00× |
| dynamic_attributes | 255,784 | 323,656 | 1.27× | 306,455 | 421,386 | 1.38× |
| interpolation | 2,149,584 | 2,407,987 | 1.12× | 2,964,330 | 3,067,610 | 1.03× |
| multiline | 1,670,615 | 2,047,244 | 1.23× | 2,399,103 | 2,844,133 | 1.19× |
| static | 9,108,701 | 11,788,052 | 1.29× | 10,639,674 | 12,936,613 | 1.22× |
| typical | 393,049 | 512,682 | 1.30× | 440,631 | 649,123 | 1.47× |
| whitespace | 2,832,046 | 3,327,058 | 1.17× | 3,972,056 | 4,128,554 | 1.04× |

</details>

With YJIT enabled, the two engines rendered `control_flow` at about the same rate. Both rendered just over two million pages per second, and the difference fell within the measurement error.

## Method

- Ruby 4.0.10 on Ubuntu 22.04 under WSL2, Intel Core i9-14900K
- Slim 5.2.2, Temple 0.10.3, Tilt 2.4.0 and benchmark-ips 2.15.1
- Two seconds of warmup and five seconds of measurement per engine and template
- Separate processes for each phase, first with YJIT off and then with YJIT on

We repeated the full compile benchmark with YJIT enabled because throughput varied widely for `interpolation` and `whitespace`. The compile table and charts use the second run for YJIT on.

The repository, templates and gems were on the Linux filesystem. Both engines used their default options. The [scripts](https://github.com/r7kamura/slimi/blob/11ab39a212320fd64402686da27e4f265bd33b3f/benchmark/README.md) read the templates before timing. Ratios use the rates reported by benchmark-ips before rounding to whole operations per second. Small differences can change direction across runs.

To repeat the comparison, run these commands from the repository root with Ruby 4.0.10 and YJIT support.

```sh
export BUNDLE_VERSION=system BUNDLE_FROZEN=true
bundle install

for phase in parse compile render; do
  bundle exec ruby --disable-yjit "benchmark/$phase.rb"
  bundle exec ruby --yjit "benchmark/$phase.rb"
done
```
