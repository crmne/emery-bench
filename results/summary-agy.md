# Benchmark Summary (`v1-agy`)

Total recorded sessions: **42** (21 end-to-end Phase 1 + Phase 2 runs across 3 tasks).

## Overall Comparison (Phase 1 + Phase 2 Combined Medians)

| Language | P1 Pass | P2 Pass | Med Output Tok | Med Input Tok | Med Active Time | Med Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery** | 3/3 | 3/3 | 19,420 | 78,583 | 174.4s | 0.0 | 225 | 1,494 | 12.1 MB |
| **Rust** | 3/3 | 3/3 | 20,242 | 65,328 | 149.0s | 0.0 | 300 | 2,082 | 12.1 MB |
| **Go** | 3/3 | 3/3 | 19,406 | 74,052 | 151.8s | 0.0 | 649 | 4,595 | 12.1 MB |
| **Blood** | 3/3 | 3/3 | 26,994 | 103,930 | 233.8s | 0.0 | 422 | 2,439 | 12.1 MB |
| **TypeScript** | 3/3 | 3/3 | 19,344 | 65,124 | 146.2s | 0.0 | 375 | 2,912 | 55.3 MB |
| **Ruby** | 3/3 | 3/3 | 15,158 | 54,203 | 150.2s | 0.0 | 214 | 1,322 | 19.3 MB |
| **Python** | 3/3 | 3/3 | 16,874 | 57,036 | 122.2s | 0.0 | 194 | 1,407 | 49.5 MB |

## Breakdown by Task (Phase 1 + Phase 2 Combined)

| Task | Language | P1/P2 Pass | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `logstats` | Emery | 1/1 of 1 | 16,718 | 70,822 | 153.2s | 207 | 1,125 | 5.3 | 12.1 MB |
| `logstats` | Rust | 1/1 of 1 | 20,242 | 65,328 | 149.0s | 300 | 2,082 | 4.1 | 12.1 MB |
| `logstats` | Go | 1/1 of 1 | 19,406 | 63,581 | 151.8s | 597 | 4,082 | 10.6 | 12.1 MB |
| `logstats` | Blood | 1/1 of 1 | 26,994 | 96,552 | 221.0s | 353 | 2,163 | 8.4 | 12.1 MB |
| `logstats` | TypeScript | 1/1 of 1 | 19,344 | 65,124 | 146.2s | 290 | 2,182 | 33.5 | 55.3 MB |
| `logstats` | Ruby | 1/1 of 1 | 15,158 | 53,438 | 105.9s | 168 | 906 | 62.9 | 18.6 MB |
| `logstats` | Python | 1/1 of 1 | 16,874 | 57,036 | 122.2s | 186 | 1,217 | 49.4 | 49.1 MB |
| `scheduler` | Emery | 1/1 of 1 | 19,420 | 82,754 | 174.4s | 225 | 1,494 | 2.2 | 12.1 MB |
| `scheduler` | Rust | 1/1 of 1 | 15,402 | 56,072 | 111.5s | 250 | 1,851 | 1.6 | 12.1 MB |
| `scheduler` | Go | 1/1 of 1 | 18,667 | 76,087 | 144.1s | 649 | 4,595 | 2.4 | 12.1 MB |
| `scheduler` | Blood | 1/1 of 1 | 25,090 | 103,930 | 233.8s | 422 | 2,439 | 1.5 | 12.1 MB |
| `scheduler` | TypeScript | 1/1 of 1 | 17,498 | 60,921 | 124.7s | 375 | 2,912 | 13.6 | 40.1 MB |
| `scheduler` | Ruby | 1/1 of 1 | 14,930 | 54,203 | 150.2s | 214 | 1,322 | 30.8 | 19.6 MB |
| `scheduler` | Python | 1/1 of 1 | 14,759 | 55,441 | 113.9s | 194 | 1,407 | 28.7 | 49.5 MB |
| `expr` | Emery | 1/1 of 1 | 24,844 | 78,583 | 201.2s | 687 | 4,192 | 8.0 | 12.1 MB |
| `expr` | Rust | 1/1 of 1 | 26,615 | 74,939 | 175.9s | 678 | 4,780 | 8.3 | 12.0 MB |
| `expr` | Go | 1/1 of 1 | 23,223 | 74,052 | 168.2s | 715 | 4,612 | 10.3 | 12.1 MB |
| `expr` | Blood | 1/1 of 1 | 40,564 | 124,420 | 285.2s | 764 | 4,926 | 4.8 | 12.1 MB |
| `expr` | TypeScript | 1/1 of 1 | 24,485 | 69,468 | 184.9s | 616 | 4,605 | 27.0 | 61.8 MB |
| `expr` | Ruby | 1/1 of 1 | 23,762 | 86,007 | 169.6s | 453 | 2,175 | 122.2 | 19.3 MB |
| `expr` | Python | 1/1 of 1 | 22,166 | 82,771 | 159.8s | 396 | 2,748 | 133.9 | 49.6 MB |
