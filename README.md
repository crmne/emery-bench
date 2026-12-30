# emery-bench

**What is the best programming language for coding agents?**

`emery-bench` is a reproducible, multi-language coding-agent benchmark comparing **[Emery](https://emery-lang.org)** (Rust written as Ruby), **Rust**, **Blood** (Anomaly's language for agents), **Ruby**, and **Rattle** (Anthropic's formally verified language) on the exact same tasks, hidden test suites, and runtime stress workloads.

Every run is recorded in [results/runs.jsonl](results/runs.jsonl) with full token counts, active wall-clock time, compile failures, owned code size, and quiet sequential runtime + peak RSS measurements. Nothing is cherry-picked.

---

## Headline Results (96 Live Agent Sessions, 48 End-to-End Runs)

Three realistic, stdlib-only tasks (`logstats`, `scheduler`, and held-out `expr`), each built in **Phase 1 (from scratch)** and extended in **Phase 2 (a fresh agent session on the surviving codebase)** across **Codex** (3 randomized blocks per task, 72 sessions) and **Claude Code** (1 randomized block per task, 24 sessions).

### Combined Medians (Phase 1 + Phase 2, All 96 Sessions)

| Language | P1 Pass | P2 Pass | Med Output Tok | Med Input Tok | Med Active Time | Med Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery** | 12/12 | 12/12 | **5,240** | 429,321 | 130.7s | 2.0 | **127** | **1,169** | **12.1 MB** |
| **Rust** | 12/12 | 12/12 | 5,283 | 265,100 | 125.6s | 0.0 | 201 | 1,701 | 12.1 MB |
| **Blood** | 12/12 | 12/12 | 6,387 | 619,493 | 182.5s | 3.0 | 180 | 1,778 | 12.1 MB |
| **Ruby** | 12/12 | 12/12 | 3,438 | 214,929 | 91.0s | 0.0 | 113 | 880 | 19.5 MB |

### Breakdown by Task (Combined Phase 1 + Phase 2 Medians)

| Task | Language | Pass | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `logstats` (30k lines) | **Emery** | 4/4 | **4,573** | 383,284 | 130.7s | **122** | **1,121** | **13.9** | 12.1 MB |
| `logstats` (30k lines) | Rust | 4/4 | 5,290 | 262,619 | 125.6s | 195 | 1,691 | 15.9 | 12.1 MB |
| `logstats` (30k lines) | Blood | 4/4 | 6,558 | 716,345 | 193.0s | 177 | 1,722 | 20.4 | 12.0 MB |
| `logstats` (30k lines) | Ruby | 4/4 | 3,070 | 216,450 | 85.4s | 85 | 648 | 125.7 | 19.5 MB |
| `scheduler` (2k DAG) | **Emery** | 4/4 | 5,002 | 448,755 | 112.3s | **120** | **1,124** | 4.1 | 12.1 MB |
| `scheduler` (2k DAG) | Rust | 4/4 | 4,635 | 221,580 | 110.9s | 180 | 1,531 | 2.7 | 12.1 MB |
| `scheduler` (2k DAG) | Blood | 4/4 | 6,006 | 650,782 | 164.6s | 126 | 1,338 | 3.2 | 12.1 MB |
| `scheduler` (2k DAG) | Ruby | 4/4 | 3,636 | 204,744 | 90.4s | 113 | 880 | 47.7 | 17.9 MB |
| `expr` (10k evals) | **Emery** | 4/4 | 6,737 | 547,399 | 157.4s | **232** | **1,981** | 16.6 | 12.1 MB |
| `expr` (10k evals) | Rust | 4/4 | 5,790 | 298,375 | 153.6s | 262 | 2,119 | 10.6 | 12.0 MB |
| `expr` (10k evals) | Blood | 4/4 | 6,387 | 532,045 | 179.0s | 237 | 2,107 | 7.3 | 12.1 MB |
| `expr` (10k evals) | Ruby | 4/4 | 3,632 | 211,610 | 100.8s | 164 | 1,081 | 182.6 | 20.7 MB |

See per-driver summaries in [results/summary-codex.md](results/summary-codex.md) (72 sessions) and [results/summary-claude.md](results/summary-claude.md) (24 sessions).

---

## Charts

### Quadrant & Pareto Frontier Plots (Up and to the Right = Better)

![Lines of Code vs. Runtime Speed](https://raw.githubusercontent.com/crmne/emery-bench/53e72ce/charts/pareto_code_vs_speed.svg)

![Agent Output Tokens vs. Runtime Speed](https://raw.githubusercontent.com/crmne/emery-bench/53e72ce/charts/pareto_tokens_vs_speed.svg)

![Agent Output Tokens vs. Lines of Code](https://raw.githubusercontent.com/crmne/emery-bench/53e72ce/charts/pareto_tokens_vs_code.svg)

![Peak Memory vs. Runtime Speed](https://raw.githubusercontent.com/crmne/emery-bench/53e72ce/charts/pareto_speed_vs_memory.svg)

![Agent Active Time vs. Total Input Tokens](https://raw.githubusercontent.com/crmne/emery-bench/53e72ce/charts/pareto_novelty_tax.svg)

### Per-Task Breakdown

![Final Owned Code (SLOC)](https://raw.githubusercontent.com/crmne/emery-bench/53e72ce/charts/owned_code.svg)

![Agent Output Tokens](https://raw.githubusercontent.com/crmne/emery-bench/53e72ce/charts/output_tokens.svg)

![Runtime Latency on Hidden Stress Workloads](https://raw.githubusercontent.com/crmne/emery-bench/53e72ce/charts/runtime_speed.svg)

---

## Static Token Compression (Experiment 0)

Across 1,122 real `.ey` files in five Emery projects (`binari`, `emery_llm`, `publishing_assistant`, `music_emery`, `hx_proto_emery`), Emery source uses **23.6% fewer lexical tokens** and **23.5% fewer SLOC** than the equivalent `emery emit` Rust (`1,268,143` vs. `1,660,784` tokens). Full data in [results/token_audit.json](results/token_audit.json).

---

## Key Findings

1. **Emery sits on the Pareto frontier.** It matches Ruby's code density (**127 vs. 113 SLOC**, **-36.8% less code than Rust** and **-29.4% less than Blood**), uses fewer output tokens than both Rust and Blood on Codex across every task (**4,702 vs. 5,074 Rust and 6,184 Blood**), keeps `rustc`'s borrow checker and Cargo ecosystem, and runs **9x to 12x faster than Ruby** at **62% of the peak RSS** (12.1 MB vs. 19.5 MB).
2. **Brand-new languages pay a heavy novelty tax.** Blood (`v0.0.28`, with its official 18 KB `SKILL.md`) required **44% more input tokens** (619k vs. 429k), **22% more output tokens** (6,387 vs. 5,240), and **40% more active wall-clock time** (182.5s vs. 130.7s) than Emery, while still producing Rust-sized code (180 SLOC). Because Emery reuses Ruby and Rust priors that models already know, its novelty tax is much smaller.
3. **Normalized compiler flags matter.** Blood defaults to `BLOOD_CPU=native` (enabling AVX2/AVX-512 on x86-64), whereas `rustc -O` defaults to baseline SSE2. In `arms.yml`, Rust and Emery compile with `-O -C target-cpu=native` for an apples-to-apples comparison. On `logstats` (30,000 lines), Emery ran in **13.9 ms** vs. Rust's **15.9 ms** and Blood's **20.4 ms**.
4. **Honest caveat on input tokens.** Pure Rust and Ruby still use fewer *input* tokens (265k and 215k vs. Emery's 429k) because they need no `SKILL.md` in context and hit zero compile retries. Shrinking Emery's skill and eliminating the remaining small compiler friction points will narrow that gap further.

---

## Methodology & Toolchains

- **Toolchains pinned in this run**:
  - `emery 0.1.0` (with bundled [skills/emery/SKILL.md](skills/emery/SKILL.md))
  - `rustc 1.101.0` (`--edition=2024 -O -C target-cpu=native`)
  - `blood 0.0.28` (`#de7e0ab5`, SHA256-verified Linux x86_64 release + bundled [skills/blood/SKILL.md](skills/blood/SKILL.md))
  - `ruby 4.1.0 +PRISM` (executed with `ruby --yjit`)
- **Rattle (`anthropics/rattle`)**: Configured in [arms.yml](arms.yml), but excluded from this initial timed run because `anthropics/rattle` is an unmaintained research preview with no prebuilt binaries that requires x86-64 Linux (AVX2), 32 GiB RAM, Bazelisk, and a 4 to 6 hour self-hosting bootstrap. Once bootstrapped, set `RATTLE_BIN=/path/to/rattle` and add `rattle` to `--arms`.
- **Isolation & randomization**: Each run starts in a fresh isolated workspace with only the prompt, public example, and that arm's skill. Block order is shuffled deterministically by `--seed`. Hidden test oracles (`tasks/*/oracle.rb`) never enter the agent's workspace.
- **Quiet sequential performance pass**: Agent runs execute with `--jobs 4` for throughput, then [bin/measure_perf.rb](bin/measure_perf.rb) re-evaluates every passing Phase 2 binary sequentially on an idle CPU (5 iterations, median wall time and child `ru_maxrss`).
- **Oracle fix disclosure**: On `v1-codex` `logstats` block 3, all four languages implemented half-up rounding on `395.25 -> 395.3` as specified in `change.md`, while the initial `oracle.rb` used Ruby's `format("%.1f")` (half-to-even `395.2`). We fixed `oracle.rb` to use exact integer half-up rounding and re-scored all saved Phase 2 binaries without re-running any agent.

---

## Reproduce

```sh
# 1. Install pinned Blood (v0.0.28 + SHA256 check) and verify all toolchains
ruby bin/setup_toolchains.rb --install-blood --emery /path/to/emery

# 2. Run the 3-task, 4-language benchmark (Phase 1 + Phase 2)
ruby bin/run_bench.rb \
  --arms rust,emery-skill,ruby,blood \
  --tasks logstats,scheduler,expr \
  --blocks 3 --phase2 --jobs 4 \
  --seed 20261230 --eval-seed 4000 \
  --driver codex --label my-run \
  --emery /path/to/emery

# 3. Run the quiet sequential performance pass
ruby bin/measure_perf.rb --label my-run --emery /path/to/emery

# 4. Generate Markdown tables and SVG charts
ruby bin/report.rb --label my-run --charts --out results/summary.md
```

## License

MIT. See [LICENSE](LICENSE).
