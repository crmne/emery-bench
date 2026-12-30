# Phase 2 Change Request: Filtering and Slowest Endpoints

Extend your existing `logstats` program with two optional flags that may appear before or after the file path:

1. `--min-ms <N>` (non-negative integer):
   - Ignore valid records whose `ms < N` when computing `total`, per-service stats, and top paths.
   - Malformed lines are still counted in `malformed=<malformed_count>`.
2. `--top <K>` (positive integer):
   - After the per-service lines, print a blank line followed by up to `K` lines for the slowest `(service, path)` pairs by **average latency** (`sum_ms / count`, compared using exact integer cross-multiplication `sum_a * count_b` vs `sum_b * count_a` to avoid float drift), descending, with ties broken lexicographically by `service` then `path`:
   ```text
   top <service> <path> avg=<avg_rounded_to_1_decimal> count=<c>
   ```
   - Format `avg` to exactly 1 decimal place using half-up rounding (or standard printf `%.1f` on `sum.to_f / count`; test inputs avoid exact `.x5` ties).
   - If there are 0 valid matching records, print no `top` lines and no trailing blank line.

Keep the exact existing behavior when neither flag is passed.
