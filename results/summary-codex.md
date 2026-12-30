# Benchmark Summary (`v1-codex`)

Total recorded sessions: **72** (36 end-to-end Phase 1 + Phase 2 runs across 3 tasks).

## Overall Comparison (Phase 1 + Phase 2 Combined Medians)

| Language | P1 Pass | P2 Pass | Med Output Tok | Med Input Tok | Med Active Time | Med Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery** | 9/9 | 9/9 | 4,702 | 407,596 | 137.1s | 2.0 | 126 | 1,160 | 12.1 MB |
| **Rust** | 9/9 | 9/9 | 5,074 | 264,361 | 129.3s | 0.0 | 203 | 1,709 | 12.1 MB |
| **Blood** | 9/9 | 9/9 | 6,184 | 607,103 | 189.4s | 3.0 | 178 | 1,709 | 12.1 MB |
| **Ruby** | 9/9 | 9/9 | 3,291 | 195,106 | 92.3s | 0.0 | 106 | 880 | 19.5 MB |

## Breakdown by Task (Phase 1 + Phase 2 Combined)

| Task | Language | P1/P2 Pass | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `logstats` | Emery | 3/3 of 3 | 4,444 | 353,047 | 124.2s | 125 | 1,160 | 14.0 | 12.1 MB |
| `logstats` | Rust | 3/3 of 3 | 5,087 | 259,400 | 129.3s | 199 | 1,693 | 16.4 | 12.1 MB |
| `logstats` | Blood | 3/3 of 3 | 6,184 | 656,737 | 194.9s | 178 | 1,709 | 21.3 | 12.0 MB |
| `logstats` | Ruby | 3/3 of 3 | 3,058 | 215,476 | 89.6s | 85 | 629 | 128.7 | 19.5 MB |
| `scheduler` | Emery | 3/3 of 3 | 4,028 | 340,832 | 113.8s | 112 | 1,111 | 4.4 | 12.1 MB |
| `scheduler` | Rust | 3/3 of 3 | 4,195 | 221,446 | 112.4s | 189 | 1,542 | 2.8 | 12.1 MB |
| `scheduler` | Blood | 3/3 of 3 | 5,540 | 607,103 | 176.4s | 125 | 1,323 | 3.2 | 12.1 MB |
| `scheduler` | Ruby | 3/3 of 3 | 3,391 | 195,106 | 92.3s | 106 | 880 | 51.5 | 17.8 MB |
| `expr` | Emery | 3/3 of 3 | 5,322 | 445,120 | 173.4s | 213 | 1,767 | 19.6 | 12.1 MB |
| `expr` | Rust | 3/3 of 3 | 5,479 | 274,228 | 148.8s | 245 | 2,102 | 10.8 | 12.1 MB |
| `expr` | Blood | 3/3 of 3 | 6,384 | 521,862 | 188.6s | 222 | 2,091 | 8.1 | 12.1 MB |
| `expr` | Ruby | 3/3 of 3 | 3,484 | 178,736 | 98.5s | 162 | 1,049 | 180.5 | 20.6 MB |
