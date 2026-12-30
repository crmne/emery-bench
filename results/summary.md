# Benchmark Summary

Total recorded sessions: **96** (48 end-to-end Phase 1 + Phase 2 runs across 3 tasks).

## Overall Comparison (Phase 1 + Phase 2 Combined Medians)

| Language | P1 Pass | P2 Pass | Med Output Tok | Med Input Tok | Med Active Time | Med Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery** | 12/12 | 12/12 | 5,240 | 429,321 | 130.7s | 2.0 | 127 | 1,169 | 12.1 MB |
| **Rust** | 12/12 | 12/12 | 5,283 | 265,100 | 125.6s | 0.0 | 201 | 1,701 | 12.1 MB |
| **Blood** | 12/12 | 12/12 | 6,387 | 619,493 | 182.5s | 3.0 | 180 | 1,778 | 12.1 MB |
| **Ruby** | 12/12 | 12/12 | 3,438 | 214,929 | 91.0s | 0.0 | 113 | 880 | 19.5 MB |

## Breakdown by Task (Phase 1 + Phase 2 Combined)

| Task | Language | P1/P2 Pass | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `logstats` | Emery | 4/4 of 4 | 4,573 | 383,284 | 130.7s | 122 | 1,121 | 13.9 | 12.1 MB |
| `logstats` | Rust | 4/4 of 4 | 5,290 | 262,619 | 125.6s | 195 | 1,691 | 15.9 | 12.1 MB |
| `logstats` | Blood | 4/4 of 4 | 6,558 | 716,345 | 193.0s | 177 | 1,722 | 20.4 | 12.0 MB |
| `logstats` | Ruby | 4/4 of 4 | 3,070 | 216,450 | 85.4s | 85 | 648 | 125.7 | 19.5 MB |
| `scheduler` | Emery | 4/4 of 4 | 5,002 | 448,755 | 112.3s | 120 | 1,124 | 4.1 | 12.1 MB |
| `scheduler` | Rust | 4/4 of 4 | 4,635 | 221,580 | 110.9s | 180 | 1,531 | 2.7 | 12.1 MB |
| `scheduler` | Blood | 4/4 of 4 | 6,006 | 650,782 | 164.6s | 126 | 1,338 | 3.2 | 12.1 MB |
| `scheduler` | Ruby | 4/4 of 4 | 3,636 | 204,744 | 90.4s | 113 | 880 | 47.7 | 17.9 MB |
| `expr` | Emery | 4/4 of 4 | 6,737 | 547,399 | 157.4s | 232 | 1,981 | 16.6 | 12.1 MB |
| `expr` | Rust | 4/4 of 4 | 5,790 | 298,375 | 153.6s | 262 | 2,119 | 10.6 | 12.0 MB |
| `expr` | Blood | 4/4 of 4 | 6,387 | 532,045 | 179.0s | 237 | 2,107 | 7.3 | 12.1 MB |
| `expr` | Ruby | 4/4 of 4 | 3,632 | 211,610 | 100.8s | 164 | 1,081 | 182.6 | 20.7 MB |
