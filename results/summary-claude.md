# Benchmark Summary (`v1-claude`)

Total recorded sessions: **42** (21 end-to-end Phase 1 + Phase 2 runs across 3 tasks).

## Overall Comparison (Phase 1 + Phase 2 Combined Medians)

| Language | P1 Pass | P2 Pass | Med Output Tok | Med Input Tok | Med Active Time | Med Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery** | 3/3 | 3/3 | 9,784 | 626,848 | 97.0s | 2.0 | 128 | 1,196 | 12.0 MB |
| **Rust** | 3/3 | 3/3 | 6,559 | 265,838 | 78.2s | 0.0 | 166 | 1,576 | 12.0 MB |
| **Go** | 3/3 | 3/3 | 6,879 | 221,087 | 75.7s | 0.0 | 226 | 1,822 | 11.9 MB |
| **Blood** | 3/3 | 3/3 | 12,850 | 775,953 | 130.7s | 1.0 | 235 | 2,138 | 12.1 MB |
| **TypeScript** | 3/3 | 3/3 | 7,219 | 275,468 | 70.4s | 0.0 | 154 | 1,574 | 51.5 MB |
| **Ruby** | 3/3 | 3/3 | 6,379 | 221,126 | 58.2s | 0.0 | 132 | 1,174 | 19.7 MB |
| **Python** | 3/3 | 3/3 | 5,565 | 221,210 | 79.8s | 1.0 | 134 | 1,054 | 49.1 MB |

## Breakdown by Task (Phase 1 + Phase 2 Combined)

| Task | Language | P1/P2 Pass | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `logstats` | Emery | 1/1 of 1 | 9,784 | 626,848 | 182.9s | 118 | 1,081 | 12.8 | 12.1 MB |
| `logstats` | Rust | 1/1 of 1 | 6,297 | 265,838 | 78.2s | 166 | 1,576 | 8.8 | 12.1 MB |
| `logstats` | Go | 1/1 of 1 | 5,599 | 221,087 | 61.3s | 180 | 1,347 | 12.7 | 11.9 MB |
| `logstats` | Blood | 1/1 of 1 | 10,838 | 775,953 | 106.2s | 171 | 1,822 | 9.7 | 12.1 MB |
| `logstats` | TypeScript | 1/1 of 1 | 6,128 | 270,751 | 56.4s | 154 | 1,574 | 44.2 | 51.5 MB |
| `logstats` | Ruby | 1/1 of 1 | 3,972 | 217,423 | 39.1s | 77 | 667 | 96.4 | 19.7 MB |
| `logstats` | Python | 1/1 of 1 | 4,752 | 219,466 | 44.7s | 123 | 882 | 77.3 | 49.1 MB |
| `scheduler` | Emery | 1/1 of 1 | 7,418 | 556,677 | 72.7s | 128 | 1,196 | 1.9 | 12.0 MB |
| `scheduler` | Rust | 1/1 of 1 | 6,559 | 221,713 | 72.2s | 166 | 1,492 | 1.6 | 12.0 MB |
| `scheduler` | Go | 1/1 of 1 | 6,879 | 216,836 | 75.7s | 226 | 1,822 | 3.5 | 11.9 MB |
| `scheduler` | Blood | 1/1 of 1 | 12,850 | 871,477 | 132.7s | 235 | 2,138 | 1.8 | 12.1 MB |
| `scheduler` | TypeScript | 1/1 of 1 | 7,219 | 319,553 | 73.3s | 140 | 1,546 | 17.8 | 38.8 MB |
| `scheduler` | Ruby | 1/1 of 1 | 6,379 | 221,126 | 58.2s | 132 | 1,174 | 39.0 | 18.2 MB |
| `scheduler` | Python | 1/1 of 1 | 5,565 | 221,210 | 79.8s | 134 | 1,054 | 36.0 | 49.1 MB |
| `expr` | Emery | 1/1 of 1 | 11,143 | 649,677 | 97.0s | 250 | 2,307 | 4.5 | 12.0 MB |
| `expr` | Rust | 1/1 of 1 | 20,905 | 871,330 | 256.2s | 390 | 3,906 | 4.3 | 11.7 MB |
| `expr` | Go | 1/1 of 1 | 9,471 | 230,590 | 80.2s | 459 | 2,857 | 3.8 | 12.1 MB |
| `expr` | Blood | 1/1 of 1 | 15,704 | 542,227 | 130.7s | 308 | 3,239 | 3.7 | 11.9 MB |
| `expr` | TypeScript | 1/1 of 1 | 8,115 | 275,468 | 70.4s | 235 | 2,318 | 37.2 | 56.3 MB |
| `expr` | Ruby | 1/1 of 1 | 12,007 | 286,821 | 103.0s | 243 | 1,955 | 190.6 | 26.0 MB |
| `expr` | Python | 1/1 of 1 | 12,159 | 230,165 | 117.9s | 266 | 1,969 | 147.8 | 49.1 MB |
