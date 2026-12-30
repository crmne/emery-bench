# Phase 2 Change Request: Parallel Workers

Extend your `scheduler` program with an optional `--workers <W>` flag (positive integer, default `1`), which may appear before or after the file path.

## Parallel Scheduling Rules

Simulate `W` identical workers starting at time `t = 0`:
1. At the current time `t`, first complete all running tasks with `end == t` (freeing their workers and unblocking any dependent tasks).
2. While there is a free worker and at least one ready task, start the ready task with:
   - highest `priority`, breaking ties by
   - lexicographically smallest `<id>`.
   Record its `start = t` and `end = t + duration`.
3. If tasks are still running, advance `t` to the smallest `end` among currently running tasks and repeat from step 1.
4. When no tasks are running and no tasks are ready:
   - If not all tasks completed, print `CYCLE` and exit 0.
   - Otherwise, print every scheduled task ordered by `(start ASC, id ASC)`, followed by `makespan=<max_end>` (or `makespan=0` if the graph has 0 tasks).

Keep exact Phase 1 compatibility when `--workers` is omitted (which is equivalent to `--workers 1`).
