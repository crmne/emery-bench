# Task: `scheduler` (Deterministic Dependency-Aware Task Scheduler)

Build a command-line program that reads a UTF-8 task graph file and computes a deterministic execution schedule (or reports a cycle / invalid input).

## CLI Interface

```text
<program> <path-to-graph-file>
```

If no path is given or the file cannot be read, print a non-empty error message to stderr and exit with a non-zero status.

## Input Format

Each non-blank, non-comment (`#...`) line defines one task:

```text
task <id> priority=<int> duration=<positive-int> [after=<dep1>,<dep2>,...]
```

Rules:
- `<id>` is a non-empty string without spaces or commas.
- `priority` is a signed 32-bit integer (higher number = higher priority).
- `duration` is a positive integer (`>= 1`).
- `after=` is optional; when present, it is a comma-separated list of prerequisite task IDs.
- Duplicate task IDs, unknown dependency IDs, or malformed lines are invalid input: print a non-empty error message to stderr and exit with a non-zero status.

## Scheduling Rules (Single Worker, Phase 1)

Simulate execution on a single worker starting at time `0`:
1. A task is **ready** once all of its `after` dependencies have completed.
2. Whenever the worker is free and one or more tasks are ready, pick the ready task with:
   - highest `priority`, breaking ties by
   - lexicographically smallest `<id>` (byte/UTF-8 order).
3. Run that task to completion (`end = start + duration`).
4. Repeat until all tasks complete.

If a cycle prevents all tasks from completing, print `CYCLE` followed by a newline to stdout, nothing to stderr, and exit with status 0.

## Output Format (stdout)

When all tasks complete, print one line per scheduled task in execution order, followed by a `makespan=<total_time>` line:

```text
<id> start=<start> end=<end>
...
makespan=<total_time>
```

Print nothing to stderr and exit with status 0.

## Public Example

Given `sample.tasks`:
```text
# build pipeline
task fetch priority=10 duration=3
task lint priority=5 duration=2 after=fetch
task compile priority=20 duration=4 after=fetch
task test priority=10 duration=5 after=lint,compile
```

Expected stdout:
```text
fetch start=0 end=3
compile start=3 end=7
lint start=7 end=9
test start=9 end=14
makespan=14
```
