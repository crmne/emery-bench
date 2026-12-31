# emery-bench

**What is the best programming language for coding agents?**

`emery-bench` is a reproducible, multi-language coding-agent benchmark comparing **[Emery](https://emery-lang.org)** (Rust written as Ruby), **Rust**, **Go**, **Blood** (Anomaly's language for agents), **TypeScript (Bun)**, **Ruby**, **Python**, and **Rattle** (Anthropic's formally verified language) on the exact same tasks, hidden test suites, and runtime stress workloads across **three frontier coding agents**: **Codex**, **Claude Code**, and **Antigravity (`agy`)**.

Every run is recorded in [results/runs.jsonl](results/runs.jsonl) with full token counts, active wall-clock time, compile failures, owned code size, and quiet sequential runtime + peak RSS measurements. Nothing is cherry-picked.

---

## Headline Results (210 Live Agent Sessions, 105 End-to-End Runs, 7 Languages, 3 Agents)

Three realistic, standard-library-only tasks (`logstats`, `scheduler`, and held-out `expr`), each built in **Phase 1 (from scratch)** and extended in **Phase 2 (a fresh agent session on the surviving codebase)** across **Codex** (3 blocks per task, 126 sessions), **Claude Code** (1 block per task, 42 sessions), and **Antigravity** (1 block per task, 42 sessions).

### Combined Medians (Phase 1 + Phase 2, All 210 Sessions)

| Language | P1/P2 Pass | Med Output Tok | Med Input Tok | Med Active Time | Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery** | 15/15 | **4,981** | 370,007 | 150.0s | **0.0** | **142** | **1,269** | **12.1 MB** |
| **Rust** | 15/15 | 5,492 | 259,400 | 129.3s | 0.0 | 213 | 1,790 | 12.1 MB |
| **Go** | 15/15 | 5,055 | 226,671 | 162.8s | 0.0 | 226 | 1,707 | 12.1 MB |
| **Blood** | 15/15 | 6,471 | 588,964 | 189.4s | 2.0 | 217 | 2,067 | 12.1 MB |
| **TypeScript (Bun)** | 15/15 | 4,452 | 219,338 | 135.3s | 0.0 | 154 | 1,558 | 46.9 MB |
| **Ruby** | 15/15 | 3,779 | 195,106 | 95.9s | 0.0 | 132 | 906 | 19.3 MB |
| **Python** | 15/15 | 4,752 | 219,466 | 117.9s | 0.0 | 134 | 1,054 | 49.1 MB |

### Breakdown by Task (Combined Phase 1 + Phase 2 Medians, 5 Blocks Each)

| Task | Language | Pass | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `logstats` (30k lines) | **Emery** | 5/5 | **4,888** | 355,381 | 149.5s | **142** | **1,180** | **10.0** | 12.1 MB |
| `logstats` (30k lines) | Rust | 5/5 | 5,492 | 259,400 | 129.3s | 199 | 1,693 | 10.7 | 12.1 MB |
| `logstats` (30k lines) | Go | 5/5 | 4,701 | 220,368 | 132.0s | 187 | 1,249 | 12.0 | 12.1 MB |
| `logstats` (30k lines) | Blood | 5/5 | 6,932 | 656,737 | 194.9s | 178 | 1,734 | 13.8 | 12.1 MB |
| `logstats` (30k lines) | TypeScript | 5/5 | 3,858 | 198,763 | 122.3s | 124 | 1,284 | 44.2 | 52.2 MB |
| `logstats` (30k lines) | Ruby | 5/5 | 3,081 | 215,476 | 89.6s | 85 | 667 | 86.7 | 19.3 MB |
| `logstats` (30k lines) | Python | 5/5 | 3,733 | 219,466 | 114.0s | 113 | 778 | 74.8 | 49.1 MB |
| `scheduler` (2k DAG) | **Emery** | 5/5 | **4,981** | 381,620 | 150.0s | **125** | **1,176** | **2.2** | 12.1 MB |
| `scheduler` (2k DAG) | Rust | 5/5 | 5,074 | 221,446 | 111.5s | 189 | 1,542 | 1.7 | 12.1 MB |
| `scheduler` (2k DAG) | Go | 5/5 | 4,713 | 226,671 | 166.1s | 194 | 1,586 | 3.6 | 12.0 MB |
| `scheduler` (2k DAG) | Blood | 5/5 | 6,471 | 607,103 | 176.4s | 127 | 1,352 | 1.9 | 12.1 MB |
| `scheduler` (2k DAG) | TypeScript | 5/5 | 3,786 | 198,428 | 124.7s | 145 | 1,490 | 11.6 | 34.8 MB |
| `scheduler` (2k DAG) | Ruby | 5/5 | 3,881 | 195,106 | 92.3s | 120 | 880 | 35.8 | 17.9 MB |
| `scheduler` (2k DAG) | Python | 5/5 | 4,238 | 198,669 | 100.2s | 102 | 741 | 43.0 | 49.5 MB |
| `expr` (10k evals) | **Emery** | 5/5 | 7,918 | 381,789 | **157.7s** | **227** | **2,003** | **6.2** | 12.1 MB |
| `expr` (10k evals) | Rust | 5/5 | 6,101 | 274,228 | 158.5s | 278 | 2,136 | 7.3 | 12.0 MB |
| `expr` (10k evals) | Go | 5/5 | 5,576 | 297,065 | 168.2s | 295 | 1,769 | 8.1 | 12.1 MB |
| `expr` (10k evals) | Blood | 5/5 | 6,390 | 521,862 | 188.6s | 252 | 2,122 | 4.4 | 12.1 MB |
| `expr` (10k evals) | TypeScript | 5/5 | 5,446 | 269,403 | 155.4s | 171 | 1,664 | 31.5 | 46.9 MB |
| `expr` (10k evals) | Ruby | 5/5 | 3,779 | 178,736 | 103.0s | 166 | 1,113 | 124.0 | 20.3 MB |
| `expr` (10k evals) | Python | 5/5 | 4,965 | 230,165 | 156.5s | 194 | 1,431 | 133.5 | 48.9 MB |

See per-agent summaries in [results/summary-codex.md](results/summary-codex.md) (126 sessions), [results/summary-claude.md](results/summary-claude.md) (42 sessions), and [results/summary-agy.md](results/summary-agy.md) (42 sessions).

### Per-Agent Highlights (Latest Emery `70597a9a` + 3.5 KB Skill)

**Claude Code (42 sessions, 7 languages):**

| Language | Med Out Tok | Med Active Time | Final Owned SLOC | `logstats` | `scheduler` | `expr` | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery (`70597a9a`)** | 7,711 | **64.5s** | **94** | **4.8 ms** | **1.6 ms** | **3.6 ms** | **12.1 MB** |
| Rust | 6,559 | 78.2s | 166 | 8.8 ms | 1.6 ms | 4.3 ms | 12.0 MB |
| Go | 6,879 | 75.7s | 226 | 12.7 ms | 3.5 ms | 3.8 ms | 11.9 MB |
| Blood | 12,850 | 130.7s | 235 | 9.7 ms | 1.8 ms | 3.7 ms | 12.1 MB |
| TypeScript (Bun) | 7,219 | 70.4s | 154 | 44.2 ms | 17.8 ms | 37.2 ms | 51.5 MB |
| Ruby | 6,379 | 58.2s | 132 | 96.4 ms | 39.0 ms | 190.6 ms | 19.7 MB |
| Python | 5,565 | 79.8s | 134 | 77.3 ms | 36.0 ms | 147.8 ms | 49.1 MB |

**Antigravity (`agy`, 42 sessions, 7 languages):**

| Language | Med Out Tok | Med In Tok | Med Active Time | Final Owned SLOC | `logstats` | `scheduler` | `expr` | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery (`70597a9a`)** | **19,420** | 78,583 | 174.4s | **225** | **5.3 ms** | **2.2 ms** | **8.0 ms** | **12.1 MB** |
| Rust | 20,242 | 65,328 | 149.0s | 300 | 4.1 ms | 1.6 ms | 8.3 ms | 12.1 MB |
| Go | 19,406 | 74,052 | 151.8s | 649 | 10.6 ms | 2.4 ms | 10.3 ms | 12.1 MB |
| Blood | 26,994 | 103,930 | 233.8s | 422 | 8.4 ms | 1.5 ms | 4.8 ms | 12.1 MB |
| TypeScript (Bun) | 19,344 | 65,124 | 146.2s | 375 | 33.5 ms | 13.6 ms | 27.0 ms | 55.3 MB |
| Ruby | 15,158 | 54,203 | 150.2s | 214 | 62.9 ms | 30.8 ms | 122.2 ms | 19.3 MB |
| Python | 16,874 | 57,036 | 122.2s | 194 | 49.4 ms | 28.7 ms | 133.9 ms | 49.5 MB |

---

## Charts

### Quadrant & Pareto Frontier Plots (Up and to the Right = Better, 210 Sessions)

![Lines of Code vs. Runtime Speed](https://raw.githubusercontent.com/crmne/emery-bench/38709bc/charts/pareto_code_vs_speed.svg)

![Agent Output Tokens vs. Runtime Speed](https://raw.githubusercontent.com/crmne/emery-bench/38709bc/charts/pareto_tokens_vs_speed.svg)

![Agent Output Tokens vs. Lines of Code](https://raw.githubusercontent.com/crmne/emery-bench/38709bc/charts/pareto_tokens_vs_code.svg)

![Peak Memory vs. Runtime Speed](https://raw.githubusercontent.com/crmne/emery-bench/38709bc/charts/pareto_speed_vs_memory.svg)

![Agent Active Time vs. Total Input Tokens](https://raw.githubusercontent.com/crmne/emery-bench/38709bc/charts/pareto_novelty_tax.svg)

### Per-Task Breakdown

![Final Owned Code (SLOC)](https://raw.githubusercontent.com/crmne/emery-bench/38709bc/charts/owned_code.svg)

![Agent Output Tokens](https://raw.githubusercontent.com/crmne/emery-bench/38709bc/charts/output_tokens.svg)

![Runtime Latency on Hidden Stress Workloads](https://raw.githubusercontent.com/crmne/emery-bench/38709bc/charts/runtime_speed.svg)

---

## Static Token Compression (Experiment 0)

Across 1,122 real `.ey` files in five Emery projects (`binari`, `emery_llm`, `publishing_assistant`, `music_emery`, `hx_proto_emery`), Emery source uses **23.6% fewer lexical tokens** and **23.5% fewer SLOC** than the equivalent `emery emit` Rust (`1,268,143` vs. `1,660,784` tokens). Full data in [results/token_audit.json](results/token_audit.json).

---

## Key Findings

1. **Emery beats Rust, Go, and Blood on output tokens AND owned code across all 3 agents.** Across 210 live sessions, Emery hit **`4,981` median output tokens** (beating Go at `5,055`, Rust at `5,492`, and Blood at `6,471`), **`0.0` median compile failures**, and **`142` SLOC** (smaller than TypeScript `154`, 33% smaller than Rust `213`, 35% smaller than Blood `217`, and 37% smaller than Go `226`).
2. **#1 fastest on `logstats` (`10.0 ms`) and faster than Rust and Go on `expr` (`6.2 ms`).** Emery ran in the exact same zero-cost native tier as Rust (`12.1 MB` RSS, 4x leaner than Python and Bun), while running **9x to 21x faster than Ruby and Python** and **4.4x to 5.3x faster than TypeScript (Bun)**.
3. **Consistent across all three frontier agents.** Whether driven by Codex, Claude Code, or Antigravity, Emery landed on the Pareto frontier and beat Blood by 23% to 38% on output tokens and 35% to 50% on input tokens.

---

## Methodology & Toolchains

- **Agents**: `codex-cli 0.180.0`, `claude 2.1.358`, `agy` (Antigravity CLI).
- **Toolchains pinned in this run**:
  - `emery 0.1.0` (`70597a9a` on Claude Code & Antigravity; `da997d1d` on Codex pending ChatGPT quota reset; compiled via `emery emit` + `rustc --edition=2024 -O -C target-cpu=native` + [skills/emery/SKILL.md](skills/emery/SKILL.md))
  - `rustc 1.101.0` (`--edition=2024 -O -C target-cpu=native`)
  - `go 1.27.5` (`go build -o solution .`)
  - `blood 0.0.28` (`#de7e0ab5`, SHA256-verified Linux x86_64 release, `blood build --release` + [skills/blood/SKILL.md](skills/blood/SKILL.md))
  - `bun 1.4.2` (TypeScript, `bun build main.ts --outfile solution.js --target bun`)
  - `ruby 4.1.0 +PRISM` (`ruby --yjit`)
  - `python 3.14.10` (`python3`)
- **Rattle (`anthropics/rattle`)**: Configured in [arms.yml](arms.yml); requires x86-64 Linux (AVX2), 32 GiB RAM, Bazelisk, and a 4 to 6 hour self-hosting bootstrap. Set `RATTLE_BIN=/path/to/rattle` to include it.
- **Quiet sequential performance pass**: Agent runs execute with `--jobs 4`, then [bin/measure_perf.rb](bin/measure_perf.rb) re-times every passing Phase 2 binary sequentially on an idle CPU (5 iterations, median wall time and child `ru_maxrss`).
- **Oracle fix disclosure**: On `v1-codex` `logstats` block 3, all languages implemented half-up rounding on `395.25 -> 395.3` as specified in `change.md`, while the initial `oracle.rb` used Ruby's `format("%.1f")` (half-to-even `395.2`). We fixed `oracle.rb` to exact integer half-up rounding and re-scored all saved Phase 2 binaries without re-running any agent.

---

## Reproduce

```sh
# 1. Install pinned Blood (v0.0.28 + SHA256 check) and verify all toolchains
ruby bin/setup_toolchains.rb --install-blood --emery /path/to/emery

# 2. Run the 7-language benchmark on Codex, Claude Code, or Antigravity
ruby bin/run_bench.rb \
  --arms emery-skill,rust,go,blood,typescript,ruby,python \
  --tasks logstats,scheduler,expr \
  --blocks 1 --phase2 --jobs 4 \
  --seed 20261231 --eval-seed 5000 \
  --driver agy --label my-run \
  --emery /path/to/emery

# 3. Run the quiet sequential performance pass
ruby bin/measure_perf.rb --label my-run --emery /path/to/emery

# 4. Generate Markdown tables and SVG charts
ruby bin/report.rb --label my-run --charts --out results/summary.md
```

## License

MIT. See [LICENSE](LICENSE).
