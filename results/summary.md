# Benchmark Summary

Total recorded sessions: **168** (84 end-to-end Phase 1 + Phase 2 runs across 3 tasks).

## Overall Comparison (Phase 1 + Phase 2 Combined Medians)

| Language | P1 Pass | P2 Pass | Med Output Tok | Med Input Tok | Med Active Time | Med Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery** | 12/12 | 12/12 | 5,240 | 429,321 | 130.7s | 2.0 | 127 | 1,169 | 12.1 MB |
| **Rust** | 12/12 | 12/12 | 5,283 | 265,100 | 125.6s | 0.0 | 201 | 1,701 | 12.1 MB |
| **Go** | 12/12 | 12/12 | 4,834 | 248,969 | 164.4s | 1.0 | 194 | 1,553 | 12.1 MB |
| **Blood** | 12/12 | 12/12 | 6,387 | 619,493 | 182.5s | 3.0 | 180 | 1,778 | 12.1 MB |
| **TypeScript** | 12/12 | 12/12 | 4,030 | 269,232 | 128.8s | 0.0 | 146 | 1,518 | 47.0 MB |
| **Ruby** | 12/12 | 12/12 | 3,438 | 214,929 | 91.0s | 0.0 | 113 | 880 | 19.5 MB |
| **Python** | 12/12 | 12/12 | 3,986 | 225,688 | 115.9s | 0.0 | 118 | 830 | 49.3 MB |

## Breakdown by Task (Phase 1 + Phase 2 Combined)

| Task | Language | P1/P2 Pass | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `logstats` | Emery | 4/4 of 4 | 4,573 | 383,284 | 130.7s | 122 | 1,121 | 13.9 | 12.1 MB |
| `logstats` | Rust | 4/4 of 4 | 5,290 | 262,619 | 125.6s | 195 | 1,691 | 15.9 | 12.1 MB |
| `logstats` | Go | 4/4 of 4 | 4,289 | 220,728 | 120.8s | 184 | 1,212 | 12.3 | 11.9 MB |
| `logstats` | Blood | 4/4 of 4 | 6,558 | 716,345 | 193.0s | 177 | 1,722 | 20.4 | 12.0 MB |
| `logstats` | TypeScript | 4/4 of 4 | 3,726 | 209,051 | 114.4s | 122 | 1,282 | 53.2 | 52.4 MB |
| `logstats` | Ruby | 4/4 of 4 | 3,070 | 216,450 | 85.4s | 85 | 648 | 125.7 | 19.5 MB |
| `logstats` | Python | 4/4 of 4 | 3,584 | 241,329 | 113.3s | 104 | 752 | 70.4 | 49.1 MB |
| `scheduler` | Emery | 4/4 of 4 | 5,002 | 448,755 | 112.3s | 120 | 1,124 | 4.1 | 12.1 MB |
| `scheduler` | Rust | 4/4 of 4 | 4,635 | 221,580 | 110.9s | 180 | 1,531 | 2.7 | 12.1 MB |
| `scheduler` | Go | 4/4 of 4 | 4,701 | 247,009 | 166.9s | 192 | 1,553 | 4.5 | 12.1 MB |
| `scheduler` | Blood | 4/4 of 4 | 6,006 | 650,782 | 164.6s | 126 | 1,338 | 3.2 | 12.1 MB |
| `scheduler` | TypeScript | 4/4 of 4 | 3,763 | 239,936 | 129.5s | 144 | 1,485 | 16.9 | 34.7 MB |
| `scheduler` | Ruby | 4/4 of 4 | 3,636 | 204,744 | 90.4s | 113 | 880 | 47.7 | 17.9 MB |
| `scheduler` | Python | 4/4 of 4 | 3,620 | 209,940 | 99.9s | 99 | 728 | 46.2 | 49.3 MB |
| `expr` | Emery | 4/4 of 4 | 6,737 | 547,399 | 157.4s | 232 | 1,981 | 16.6 | 12.1 MB |
| `expr` | Rust | 4/4 of 4 | 5,790 | 298,375 | 153.6s | 262 | 2,119 | 10.6 | 12.0 MB |
| `expr` | Go | 4/4 of 4 | 5,316 | 308,739 | 172.3s | 294 | 1,746 | 8.0 | 12.1 MB |
| `expr` | Blood | 4/4 of 4 | 6,387 | 532,045 | 179.0s | 237 | 2,107 | 7.3 | 12.1 MB |
| `expr` | TypeScript | 4/4 of 4 | 4,949 | 272,436 | 145.4s | 170 | 1,636 | 48.1 | 47.0 MB |
| `expr` | Ruby | 4/4 of 4 | 3,632 | 211,610 | 100.8s | 164 | 1,081 | 182.6 | 20.7 MB |
| `expr` | Python | 4/4 of 4 | 4,922 | 270,451 | 151.3s | 189 | 1,423 | 165.7 | 49.9 MB |
