# Task: `logstats` (Structured Log Aggregator)

Build a command-line program that reads a UTF-8 log file and prints per-service latency and error statistics.

## CLI Interface

```text
<program> <path-to-log-file>
```

The program takes one positional argument: the path to a UTF-8 text file.
If the file cannot be read or no path is given, print a non-empty message to stderr and exit with a non-zero status.

## Input Format

Each line in the file is either:
- Blank (empty or whitespace-only): ignore it (do not count as malformed).
- A space-separated `key=value` record containing at least these four fields (in any order, extra fields allowed):
  - `service=<non-empty string without spaces>`
  - `status=<integer HTTP status code, 100..599>`
  - `ms=<non-negative integer latency in milliseconds>`
  - `path=<non-empty string without spaces>`
- Anything else (missing required field, duplicate key, non-integer `status` or `ms`, `status` outside `100..599`, negative `ms`, token without `=`): count as **malformed** and skip it.

## Output Format (stdout)

Print a summary header line, followed by one line per service sorted lexicographically by `service` name (byte/UTF-8 order):

```text
total=<valid_count> malformed=<malformed_count>
<service> count=<n> errors=<e> p50=<p50> p95=<p95> max=<max>
```

Definitions:
- `errors`: number of valid records for that service with `status >= 500`.
- Percentiles (`p50`, `p95`): nearest-rank method on the sorted ascending list of `ms` values of length `n` (1-indexed):
  - `index = ceil(p * n / 100)` (1-indexed, so 0-indexed is `((p * n + 99) / 100) - 1`, clamped to `0..n-1`).
  - Example: for `[10, 20, 30, 40]`, `n=4`: `p50` index is `ceil(200/100)=2` -> `20`; `p95` index is `ceil(380/100)=4` -> `40`.
- Print nothing to stderr on valid input and exit with status 0.

## Public Example

Given `sample.log`:
```text
service=api status=200 ms=10 path=/items
service=api status=500 ms=40 path=/items
service=api status=200 ms=20 path=/health
service=api status=503 ms=30 path=/orders
service=auth status=200 ms=5 path=/login
broken line without equals
```

Expected stdout:
```text
total=5 malformed=1
api count=4 errors=2 p50=20 p95=40 max=40
auth count=1 errors=0 p50=5 p95=5 max=5
```
