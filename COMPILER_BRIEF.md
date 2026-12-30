# Agent-Tested Compiler Brief for Emery (`emery-bench` v1)

Evidence from 24 live coding-agent sessions (18 Codex, 6 Claude Code) in `emery-bench` (`logstats`, `scheduler`, `expr`).
In v1, Emery achieved 12/12 Phase 1 + Phase 2 passes and 127 median SLOC (vs. 201 Rust, 194 Go, 180 Blood), but averaged **2.0 compile failures** and **429k input tokens** (vs. 265k Rust).

Over 60% of Emery's compile failures came from the three concrete gaps below. Fixing these in `emery-core` (before touching `SKILL.md`) has zero runtime cost and preserves Ruby/Rust syntax rules in `DESIGN.md`.

---

## 1. Chained tuple indexing (`a.1.0`, `x.0.1`)

- **Observed failures (3 runs across `logstats` and `scheduler`)**:
  ```ruby
  left = product(&a.1.0, b.1.1)
  now = running.peek().unwrap().0.1.clone()
  ```
- **Emery today**: Lexes `1.0` / `0.1` as a float literal after `.` and fails with `error: expected identifier, found '1.0'`.
- **Rust behavior & proposed output**: `rustc` splits a decimal float token in field-access position into two tuple index projections: `(&((a.1).0), (b.1).1)` (or `&a.1.0` directly in Rust).
- **Cost & compatibility**: Zero runtime cost. Only changes code that is currently a parse error.
- **Test**: Both `a.1.0` and `x.0.1.clone()` compile and match Rust; invalid float fields like `a.1.0e2` remain rejected.

---

## 2. `mut` inference on destructured bindings and `.push(...)`

- **Observed failures (3 runs across `logstats` and `expr`)**:
  1. Tuple destructuring followed by mutation:
     ```ruby
     errors, latencies = stats
     latencies.sort!
     ```
     Emery emitted `let (errors, latencies) = stats;` without `mut` on `latencies`, causing `E0596: cannot borrow 'latencies' as mutable`.
  2. Standard-library mutating method `.push(...)` on an owned `String` / `Vec`:
     ```ruby
     word = c.to_s
     word.push(chars.next().unwrap())
     ```
     Emery emitted `let word = c.to_string();`, causing `E0596`.
  - Additionally, agents wrote explicit `mut` 10 times in a single 126-line `logstats` file out of caution.
- **Proposed output**:
  - Track mutations (`sort!`, `reverse!`, `<<`, `+=`, `.push(...)`, `.pop()`, `.insert(...)`, `.remove(...)`, `.clear()`, `.push_str(...)`, `.next()`) on individual bindings introduced by tuple destructuring, emitting `let (errors, mut latencies) = stats;`.
  - Infer `mut` on known local `String` / `Vec` / `HashMap` / `BTreeMap` bindings when mutated via standard Rust mutating methods (`.push`, `.push_str`, `.pop`, `.insert`, `.remove`, `.clear`, `.truncate`, `.extend`, `.sort_unstable`).
- **Cost & compatibility**: Zero runtime cost. Only makes previously rejected `E0596` programs compile, and lets idiomatic `.ey` drop unnecessary `mut` annotations.

---

## 3. Ruby `warn "msg"` -> `eprintln!`

- **Observed failure (Claude Code `scheduler`)**:
  ```ruby
  warn "error: #{problem}"
  ```
- **Ruby behavior**: Prints the message plus newline to stderr.
- **Proposed output**: `eprintln!("error: {}", problem);` (matching `puts` -> `println!`, while keeping user-defined `warn` methods/functions in scope taking precedence).
- **Cost & compatibility**: Zero runtime cost. Eligible under `DESIGN.md`'s Ruby-forms rule (or quick approval from Carmine).

---

## Verification Plan (Once Landed)

1. Build a fresh release `emery` binary via Takt.
2. Re-run `emery-bench` on the exact frozen seeds (`--seed 20261230 --eval-seed 4000 --label v2-compiler`) across `logstats`, `scheduler`, `expr`, plus the held-out `kvstore` task.
3. Only after measuring the compiler-only delta will we tune `SKILL.md` in a separate A/B pass.
