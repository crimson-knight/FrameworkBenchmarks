# Amber v1.4 vs Amber v2-beta on DigitalOcean

Hosted TechEmpower-style run executed on April 21, 2026.

Topology:
- client: `amber-tfb-client` (`c-4-intel`)
- server: `amber-tfb-server` (`c-8-intel`)
- database: `amber-tfb-database` (`g-4vcpu-16gb-intel`)
- network mode: `host`

Result bundles on the client host:
- Amber 1.4 benchmark: `/root/FrameworkBenchmarks/results/20260421150827`
- Amber v2 benchmark: `/root/FrameworkBenchmarks/results/20260421150247`

Notes:
- This comparison is intentionally limited to `json` and `plaintext`.
- The Amber v2 target currently measures the new router/runtime path without the older DB benchmark stack.
- Amber 1.4 emitted many `Broken pipe` `HTTP::Server::ClientError` logs during high-concurrency `plaintext`, but TechEmpower still recorded successful benchmark results.

## JSON

| Concurrency | Amber 1.4 req/s | Amber v2 req/s | Delta |
| --- | ---: | ---: | ---: |
| 16 | 79,108 | 83,650 | +5.7% |
| 32 | 139,464 | 146,698 | +5.2% |
| 64 | 189,030 | 213,319 | +12.8% |
| 128 | 197,830 | 222,934 | +12.7% |
| 256 | 203,639 | 224,152 | +10.1% |
| 512 | 200,624 | 237,156 | +18.2% |

Summary:
- mean throughput gain: `1.108x`
- geometric mean throughput gain: `1.107x`

## Plaintext

| Pipeline Concurrency | Amber 1.4 req/s | Amber v2 req/s | Delta |
| --- | ---: | ---: | ---: |
| 256 | 476,732 | 695,836 | +46.0% |
| 1024 | 455,288 | 671,234 | +47.4% |
| 4096 | 410,190 | 655,276 | +59.8% |
| 16384 | 354,072 | 612,762 | +73.1% |

Summary:
- mean throughput gain: `1.566x`
- geometric mean throughput gain: `1.562x`

## Takeaway

For this hosted run, Amber v2 is modestly faster on `json` and substantially faster on `plaintext`. The biggest wins show up under heavier keep-alive / pipelined load, which lines up with the router and hot-path cleanup work benefiting very small request handlers the most.
