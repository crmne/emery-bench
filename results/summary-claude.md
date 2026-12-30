# Benchmark Summary (`v1-claude`)

Total recorded sessions: **24** (12 end-to-end Phase 1 + Phase 2 runs across 3 tasks).

## Overall Comparison (Phase 1 + Phase 2 Combined Medians)

| Language | P1 Pass | P2 Pass | Med Output Tok | Med Input Tok | Med Active Time | Med Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery** | 3/3 | 3/3 | 9,784 | 626,848 | 97.0s | 2.0 | 128 | 1,196 | 12.1 MB |
| **Rust** | 3/3 | 3/3 | 6,559 | 265,838 | 78.2s | 0.0 | 166 | 1,576 | 12.1 MB |
| **Blood** | 3/3 | 3/3 | 12,850 | 775,953 | 130.7s | 1.0 | 235 | 2,138 | 12.1 MB |
| **Ruby** | 3/3 | 3/3 | 6,379 | 221,126 | 58.2s | 0.0 | 132 | 1,174 | 19.4 MB |

## Breakdown by Task (Phase 1 + Phase 2 Combined)

| Task | Language | P1/P2 Pass | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `logstats` | Emery | 1/1 of 1 | 9,784 | 626,848 | 182.9s | 118 | 1,081 | 13.7 | 12.1 MB |
| `logstats` | Rust | 1/1 of 1 | 6,297 | 265,838 | 78.2s | 166 | 1,576 | 8.0 | 12.1 MB |
| `logstats` | Blood | 1/1 of 1 | 10,838 | 775,953 | 106.2s | 171 | 1,822 | 11.7 | 12.1 MB |
| `logstats` | Ruby | 1/1 of 1 | 3,972 | 217,423 | 39.1s | 77 | 667 | 94.7 | 19.4 MB |
| `scheduler` | Emery | 1/1 of 1 | 7,418 | 556,677 | 72.7s | 128 | 1,196 | 2.0 | 12.1 MB |
| `scheduler` | Rust | 1/1 of 1 | 6,559 | 221,713 | 72.2s | 166 | 1,492 | 1.6 | 12.1 MB |
| `scheduler` | Blood | 1/1 of 1 | 12,850 | 871,477 | 132.7s | 235 | 2,138 | 1.8 | 12.1 MB |
| `scheduler` | Ruby | 1/1 of 1 | 6,379 | 221,126 | 58.2s | 132 | 1,174 | 37.6 | 18.4 MB |
| `expr` | Emery | 1/1 of 1 | 11,143 | 649,677 | 97.0s | 250 | 2,307 | 4.3 | 12.0 MB |
| `expr` | Rust | 1/1 of 1 | 20,905 | 871,330 | 256.2s | 390 | 3,906 | 4.0 | 12.0 MB |
| `expr` | Blood | 1/1 of 1 | 15,704 | 542,227 | 130.7s | 308 | 3,239 | 3.4 | 12.1 MB |
| `expr` | Ruby | 1/1 of 1 | 12,007 | 286,821 | 103.0s | 243 | 1,955 | 184.8 | 26.1 MB |
