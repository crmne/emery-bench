# Benchmark Summary (`v1-codex`)

Total recorded sessions: **126** (63 end-to-end Phase 1 + Phase 2 runs across 3 tasks).

## Overall Comparison (Phase 1 + Phase 2 Combined Medians)

| Language | P1 Pass | P2 Pass | Med Output Tok | Med Input Tok | Med Active Time | Med Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery** | 9/9 | 9/9 | 4,702 | 407,596 | 137.1s | 2.0 | 126 | 1,160 | 12.1 MB |
| **Rust** | 9/9 | 9/9 | 5,074 | 264,361 | 129.3s | 0.0 | 203 | 1,709 | 12.1 MB |
| **Go** | 9/9 | 9/9 | 4,701 | 285,903 | 167.8s | 1.0 | 194 | 1,519 | 12.1 MB |
| **Blood** | 9/9 | 9/9 | 6,184 | 607,103 | 189.4s | 3.0 | 178 | 1,709 | 12.0 MB |
| **TypeScript** | 9/9 | 9/9 | 3,786 | 219,338 | 135.6s | 0.0 | 145 | 1,479 | 46.8 MB |
| **Ruby** | 9/9 | 9/9 | 3,291 | 195,106 | 92.3s | 0.0 | 106 | 880 | 19.1 MB |
| **Python** | 9/9 | 9/9 | 3,486 | 263,191 | 133.5s | 0.0 | 102 | 741 | 48.9 MB |

## Breakdown by Task (Phase 1 + Phase 2 Combined)

| Task | Language | P1/P2 Pass | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `logstats` | Emery | 3/3 of 3 | 4,444 | 353,047 | 124.2s | 125 | 1,160 | 11.2 | 12.1 MB |
| `logstats` | Rust | 3/3 of 3 | 5,087 | 259,400 | 129.3s | 199 | 1,693 | 10.9 | 12.1 MB |
| `logstats` | Go | 3/3 of 3 | 3,877 | 220,368 | 132.0s | 187 | 1,175 | 12.0 | 12.1 MB |
| `logstats` | Blood | 3/3 of 3 | 6,184 | 656,737 | 194.9s | 178 | 1,709 | 14.4 | 12.0 MB |
| `logstats` | TypeScript | 3/3 of 3 | 3,594 | 198,763 | 122.3s | 120 | 1,280 | 59.5 | 52.2 MB |
| `logstats` | Ruby | 3/3 of 3 | 3,058 | 215,476 | 89.6s | 85 | 629 | 86.7 | 19.3 MB |
| `logstats` | Python | 3/3 of 3 | 3,435 | 263,191 | 114.0s | 95 | 726 | 74.8 | 49.1 MB |
| `scheduler` | Emery | 3/3 of 3 | 4,028 | 340,832 | 113.8s | 112 | 1,111 | 2.7 | 12.1 MB |
| `scheduler` | Rust | 3/3 of 3 | 4,195 | 221,446 | 112.4s | 189 | 1,542 | 1.7 | 12.1 MB |
| `scheduler` | Go | 3/3 of 3 | 4,689 | 267,347 | 167.8s | 189 | 1,519 | 3.8 | 12.0 MB |
| `scheduler` | Blood | 3/3 of 3 | 5,540 | 607,103 | 176.4s | 125 | 1,323 | 2.0 | 12.0 MB |
| `scheduler` | TypeScript | 3/3 of 3 | 3,740 | 198,428 | 139.4s | 145 | 1,479 | 11.4 | 34.6 MB |
| `scheduler` | Ruby | 3/3 of 3 | 3,391 | 195,106 | 92.3s | 106 | 880 | 35.8 | 17.8 MB |
| `scheduler` | Python | 3/3 of 3 | 3,002 | 198,669 | 100.2s | 96 | 714 | 45.6 | 49.6 MB |
| `expr` | Emery | 3/3 of 3 | 5,322 | 445,120 | 173.4s | 213 | 1,767 | 14.2 | 12.1 MB |
| `expr` | Rust | 3/3 of 3 | 5,479 | 274,228 | 148.8s | 245 | 2,102 | 7.3 | 12.0 MB |
| `expr` | Go | 3/3 of 3 | 5,055 | 320,412 | 181.8s | 292 | 1,723 | 8.1 | 12.1 MB |
| `expr` | Blood | 3/3 of 3 | 6,384 | 521,862 | 188.6s | 222 | 2,091 | 4.4 | 12.1 MB |
| `expr` | TypeScript | 3/3 of 3 | 4,452 | 269,403 | 155.4s | 168 | 1,608 | 31.5 | 46.8 MB |
| `expr` | Ruby | 3/3 of 3 | 3,484 | 178,736 | 98.5s | 162 | 1,049 | 124.0 | 20.3 MB |
| `expr` | Python | 3/3 of 3 | 4,878 | 310,737 | 156.5s | 183 | 1,415 | 127.0 | 48.9 MB |
