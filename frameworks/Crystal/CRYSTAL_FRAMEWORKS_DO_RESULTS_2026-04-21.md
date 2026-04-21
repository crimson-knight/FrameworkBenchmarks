# Crystal frameworks on DigitalOcean

Hosted TechEmpower-style `json` and `plaintext` run executed on April 21, 2026.

Topology:
- client: `amber-tfb-client` (`c-4-intel`)
- server: `amber-tfb-server` (`c-8-intel`)
- database: `amber-tfb-database` (`g-4vcpu-16gb-intel`)
- network mode: `host`

Result bundle on the client host:
- Crystal-only benchmark batch: `/root/FrameworkBenchmarks/results/20260421160558`

## JSON peak throughput

| Rank | Framework | Best req/s | Best level |
| --- | --- | ---: | ---: |
| 1 | crystal | 228,545 | 128 |
| 2 | amber-v2 | 221,757 | 128 |
| 3 | kemal | 216,689 | 128 |
| 4 | amber | 203,788 | 512 |
| 5 | lucky | 194,599 | 128 |
| 6 | grip | 69,160 | 256 |
| 7 | spider-gazelle | 12,481 | 512 |
| 8 | toro | 12,457 | 512 |

## Plaintext peak throughput

| Rank | Framework | Best req/s | Best level |
| --- | --- | ---: | ---: |
| 1 | crystal | 819,512 | 256 |
| 2 | spider-gazelle | 805,902 | 256 |
| 3 | toro | 804,002 | 256 |
| 4 | amber-v2 | 696,080 | 256 |
| 5 | kemal | 587,845 | 256 |
| 6 | amber | 476,010 | 1024 |
| 7 | lucky | 368,978 | 256 |
| 8 | grip | 159,587 | 256 |

## Amber v2 vs Amber 1.4 in the Crystal batch

Using each framework's best measured point in this batch:

- `json`: Amber v2 `221,757 req/s` vs Amber `203,788 req/s` (`+8.8%`)
- `plaintext`: Amber v2 `696,080 req/s` vs Amber `476,010 req/s` (`+46.2%`)

Takeaway:
- Amber v2 finished `#2` among the Crystal entries on `json`.
- Amber v2 finished `#4` among the Crystal entries on `plaintext`.
- Amber v2 beat Amber 1.4 on both tests, with the larger gain on `plaintext`.
