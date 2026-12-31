# Benchmark Summary

Total recorded sessions: **210** (105 end-to-end Phase 1 + Phase 2 runs across 3 tasks).

## Overall Comparison (Phase 1 + Phase 2 Combined Medians)

| Language | P1 Pass | P2 Pass | Med Output Tok | Med Input Tok | Med Active Time | Med Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery** | 15/15 | 15/15 | 4,981 | 370,007 | 150.0s | 0.0 | 142 | 1,269 | 12.1 MB |
| **Rust** | 15/15 | 15/15 | 5,492 | 259,400 | 129.3s | 0.0 | 213 | 1,790 | 12.1 MB |
| **Go** | 15/15 | 15/15 | 5,055 | 226,671 | 162.8s | 0.0 | 226 | 1,707 | 12.1 MB |
| **Blood** | 15/15 | 15/15 | 6,471 | 588,964 | 189.4s | 2.0 | 217 | 2,067 | 12.1 MB |
| **TypeScript** | 15/15 | 15/15 | 4,452 | 219,338 | 135.3s | 0.0 | 154 | 1,558 | 46.9 MB |
| **Ruby** | 15/15 | 15/15 | 3,779 | 195,106 | 95.9s | 0.0 | 132 | 906 | 19.3 MB |
| **Python** | 15/15 | 15/15 | 4,752 | 219,466 | 117.9s | 0.0 | 134 | 1,054 | 49.1 MB |

## Breakdown by Task (Phase 1 + Phase 2 Combined)

| Task | Language | P1/P2 Pass | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `logstats` | Emery | 5/5 of 5 | 4,888 | 355,381 | 149.5s | 142 | 1,180 | 10.0 | 12.1 MB |
| `logstats` | Rust | 5/5 of 5 | 5,492 | 259,400 | 129.3s | 199 | 1,693 | 10.7 | 12.1 MB |
| `logstats` | Go | 5/5 of 5 | 4,701 | 220,368 | 132.0s | 187 | 1,249 | 12.0 | 12.1 MB |
| `logstats` | Blood | 5/5 of 5 | 6,932 | 656,737 | 194.9s | 178 | 1,734 | 13.8 | 12.1 MB |
| `logstats` | TypeScript | 5/5 of 5 | 3,858 | 198,763 | 122.3s | 124 | 1,284 | 44.2 | 52.2 MB |
| `logstats` | Ruby | 5/5 of 5 | 3,081 | 215,476 | 89.6s | 85 | 667 | 86.7 | 19.3 MB |
| `logstats` | Python | 5/5 of 5 | 3,733 | 219,466 | 114.0s | 113 | 778 | 74.8 | 49.1 MB |
| `scheduler` | Emery | 5/5 of 5 | 4,981 | 381,620 | 150.0s | 125 | 1,176 | 2.2 | 12.1 MB |
| `scheduler` | Rust | 5/5 of 5 | 5,074 | 221,446 | 111.5s | 189 | 1,542 | 1.7 | 12.1 MB |
| `scheduler` | Go | 5/5 of 5 | 4,713 | 226,671 | 166.1s | 194 | 1,586 | 3.6 | 12.0 MB |
| `scheduler` | Blood | 5/5 of 5 | 6,471 | 607,103 | 176.4s | 127 | 1,352 | 1.9 | 12.1 MB |
| `scheduler` | TypeScript | 5/5 of 5 | 3,786 | 198,428 | 124.7s | 145 | 1,490 | 11.6 | 34.8 MB |
| `scheduler` | Ruby | 5/5 of 5 | 3,881 | 195,106 | 92.3s | 120 | 880 | 35.8 | 17.9 MB |
| `scheduler` | Python | 5/5 of 5 | 4,238 | 198,669 | 100.2s | 102 | 741 | 43.0 | 49.5 MB |
| `expr` | Emery | 5/5 of 5 | 7,918 | 381,789 | 157.7s | 227 | 2,003 | 6.2 | 12.1 MB |
| `expr` | Rust | 5/5 of 5 | 6,101 | 274,228 | 158.5s | 278 | 2,136 | 7.3 | 12.0 MB |
| `expr` | Go | 5/5 of 5 | 5,576 | 297,065 | 168.2s | 295 | 1,769 | 8.1 | 12.1 MB |
| `expr` | Blood | 5/5 of 5 | 6,390 | 521,862 | 188.6s | 252 | 2,122 | 4.4 | 12.1 MB |
| `expr` | TypeScript | 5/5 of 5 | 5,446 | 269,403 | 155.4s | 171 | 1,664 | 31.5 | 46.9 MB |
| `expr` | Ruby | 5/5 of 5 | 3,779 | 178,736 | 103.0s | 166 | 1,113 | 124.0 | 20.3 MB |
| `expr` | Python | 5/5 of 5 | 4,965 | 230,165 | 156.5s | 194 | 1,431 | 133.5 | 48.9 MB |
