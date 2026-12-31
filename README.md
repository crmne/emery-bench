# emery-bench

**What is the best programming language for coding agents?**

`emery-bench` is a reproducible, multi-language coding-agent benchmark comparing **[Emery](https://emery-lang.org)** (Rust written as Ruby), **Rust**, **Go**, **Blood** (Anomaly's language for agents), **TypeScript (Bun)**, **Ruby**, **Python**, and **Rattle** (Anthropic's formally verified language) on the exact same tasks, hidden test suites, and runtime stress workloads.

Every run is recorded in [results/runs.jsonl](results/runs.jsonl) with full token counts, active wall-clock time, compile failures, owned code size, and quiet sequential runtime + peak RSS measurements. Nothing is cherry-picked.

---

## Headline Results (168 Live Agent Sessions, 84 End-to-End Runs, 7 Languages)

Three realistic, standard-library-only tasks (`logstats`, `scheduler`, and held-out `expr`), each built in **Phase 1 (from scratch)** and extended in **Phase 2 (a fresh agent session on the surviving codebase)** across **Codex** (3 randomized blocks per task, 126 sessions) and **Claude Code** (1 randomized block per task, 42 sessions).

### Combined Medians (Phase 1 + Phase 2, All 168 Sessions)

| Language | P1/P2 Pass | Med Output Tok | Med Input Tok | Med Active Time | Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery (`v5`/`v4`)** | 12/12 | **4,958** | 381,705 | 148.3s | **1.0** | **137** | **1,238** | **12.1 MB** |
| **Rust** | 12/12 | 5,283 | 265,100 | 125.6s | 0.0 | 201 | 1,701 | 12.0 MB |
| **Go** | 12/12 | 4,834 | 248,969 | 164.4s | 1.0 | 194 | 1,553 | 12.1 MB |
| **Blood** | 12/12 | 6,387 | 619,493 | 182.5s | 3.0 | 180 | 1,778 | 12.0 MB |
| **TypeScript (Bun)** | 12/12 | 4,030 | 269,232 | 128.8s | 0.0 | 146 | 1,518 | 46.8 MB |
| **Ruby** | 12/12 | 3,438 | 214,929 | 91.0s | 0.0 | 113 | 880 | 19.2 MB |
| **Python** | 12/12 | 3,986 | 225,688 | 115.9s | 0.0 | 118 | 830 | 49.1 MB |

### Breakdown by Task (Combined Phase 1 + Phase 2 Medians)

| Task | Language | Pass | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `logstats` (30k lines) | **Emery** | 4/4 | 4,887 | 360,268 | 135.4s | **137** | **1,225** | **10.1** | 12.0 MB |
| `logstats` (30k lines) | Rust | 4/4 | 5,290 | 262,619 | 125.6s | 195 | 1,691 | 10.8 | 12.1 MB |
| `logstats` (30k lines) | Go | 4/4 | 4,289 | 220,728 | 120.8s | 184 | 1,212 | 12.4 | 12.1 MB |
| `logstats` (30k lines) | Blood | 4/4 | 6,558 | 716,345 | 193.0s | 177 | 1,722 | 14.1 | 12.0 MB |
| `logstats` (30k lines) | TypeScript | 4/4 | 3,726 | 209,051 | 114.4s | 122 | 1,282 | 51.9 | 51.8 MB |
| `logstats` (30k lines) | Ruby | 4/4 | 3,070 | 216,450 | 85.4s | 85 | 648 | 91.6 | 19.5 MB |
| `logstats` (30k lines) | Python | 4/4 | 3,584 | 241,329 | 113.3s | 104 | 752 | 76.1 | 49.1 MB |
| `scheduler` (2k DAG) | **Emery** | 4/4 | 4,965 | 399,428 | 148.6s | **125** | **1,169** | **2.2** | 12.1 MB |
| `scheduler` (2k DAG) | Rust | 4/4 | 4,635 | 221,580 | 110.9s | 180 | 1,531 | 1.7 | 12.1 MB |
| `scheduler` (2k DAG) | Go | 4/4 | 4,701 | 247,009 | 166.9s | 192 | 1,553 | 3.7 | 12.0 MB |
| `scheduler` (2k DAG) | Blood | 4/4 | 6,006 | 650,782 | 164.6s | 126 | 1,338 | 1.9 | 12.0 MB |
| `scheduler` (2k DAG) | TypeScript | 4/4 | 3,763 | 239,936 | 129.5s | 144 | 1,485 | 11.5 | 34.7 MB |
| `scheduler` (2k DAG) | Ruby | 4/4 | 3,636 | 204,744 | 90.4s | 113 | 880 | 36.2 | 17.8 MB |
| `scheduler` (2k DAG) | Python | 4/4 | 3,620 | 209,940 | 99.9s | 99 | 728 | 44.3 | 49.3 MB |
| `expr` (10k evals) | **Emery** | 4/4 | 6,782 | 399,720 | **147.2s** | **212** | **1,947** | **6.1** | 12.1 MB |
| `expr` (10k evals) | Rust | 4/4 | 5,790 | 298,375 | 153.6s | 262 | 2,119 | 6.9 | 11.9 MB |
| `expr` (10k evals) | Go | 4/4 | 5,316 | 308,739 | 172.3s | 294 | 1,746 | 7.2 | 12.1 MB |
| `expr` (10k evals) | Blood | 4/4 | 6,387 | 532,045 | 179.0s | 237 | 2,107 | 4.3 | 12.0 MB |
| `expr` (10k evals) | TypeScript | 4/4 | 4,949 | 272,436 | 145.4s | 170 | 1,636 | 32.2 | 46.8 MB |
| `expr` (10k evals) | Ruby | 4/4 | 3,632 | 211,610 | 100.8s | 164 | 1,081 | 129.4 | 20.4 MB |
| `expr` (10k evals) | Python | 4/4 | 4,922 | 270,451 | 151.3s | 189 | 1,423 | 130.3 | 48.9 MB |

See per-driver summaries in [results/summary-codex.md](results/summary-codex.md) and [results/summary-claude.md](results/summary-claude.md).

### Emery Agent-Tested Progression (`v1` -> `v2` Compiler -> `v3` Tuned Skill)

| Emery Version | Med Out Tok | Med In Tok | Med Time | Compile Fails | Owned SLOC | GeoMean Runtime (`logstats` / `scheduler` / `expr`) |
| --- | ---: | ---: | ---: | ---: | ---: | ---: |
| `v1` baseline | 5,240 | 429,320 | 130.7s | 2.0 | 127 | 7.36 ms (`11.4` / `2.6` / `13.4`) |
| `v2` compiler fixes (`da997d1d`) | 5,910 | 489,886 | 160.6s | **1.0** | 132 | 6.37 ms (`9.8` / `2.4` / `11.0`) |
| `v3` compiler + 4.7 KB skill | 5,780 | **375,077** | 152.9s | **1.0** | 146 | **4.82 ms** (`9.7` / `1.9` / `6.0`) |
| `v4` compiler (`da997d1d`) + 3.5 KB skill | 4,965 | 417,186 | 149.8s | 1.5 | 137 | 5.17 ms (`10.1` / `2.2` / `6.1`) |
| **`v5` latest (`70597a9a` Claude + `da997d1d` Codex)** | **4,958** | **381,705** | **148.3s** | **1.0** | **137** | **5.17 ms** (`10.1` / `2.2` / `6.1`) |

### Latest Emery (`70597a9a`) on Claude Code Alone (42 Sessions, 7 Languages)

| Language | Med Out Tok | Med Active Time | Final Owned SLOC | `logstats` | `scheduler` | `expr` | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery (`70597a9a`)** | 7,711 | **64.5s** | **94** | **4.8 ms** | **1.6 ms** | **3.6 ms** | **12.1 MB** |
| Rust | 6,559 | 78.2s | 166 | 8.8 ms | 1.6 ms | 4.3 ms | 12.0 MB |
| Go | 6,879 | 75.7s | 226 | 12.7 ms | 3.5 ms | 3.8 ms | 11.9 MB |
| Blood | 12,850 | 130.7s | 235 | 9.7 ms | 1.8 ms | 3.7 ms | 12.1 MB |
| TypeScript (Bun) | 7,219 | 70.4s | 154 | 44.2 ms | 17.8 ms | 37.2 ms | 51.5 MB |
| Ruby | 6,379 | 58.2s | 132 | 96.4 ms | 39.0 ms | 190.6 ms | 19.7 MB |
| Python | 5,565 | 79.8s | 134 | 77.3 ms | 36.0 ms | 147.8 ms | 49.1 MB |

---

## Charts

### Quadrant & Pareto Frontier Plots (Up and to the Right = Better, with IQR/Range Whiskers)

![Lines of Code vs. Runtime Speed](https://raw.githubusercontent.com/crmne/emery-bench/f191e18/charts/pareto_code_vs_speed.svg)

![Agent Output Tokens vs. Runtime Speed](https://raw.githubusercontent.com/crmne/emery-bench/f191e18/charts/pareto_tokens_vs_speed.svg)

![Agent Output Tokens vs. Lines of Code](https://raw.githubusercontent.com/crmne/emery-bench/f191e18/charts/pareto_tokens_vs_code.svg)

![Peak Memory vs. Runtime Speed](https://raw.githubusercontent.com/crmne/emery-bench/f191e18/charts/pareto_speed_vs_memory.svg)

![Agent Active Time vs. Total Input Tokens](https://raw.githubusercontent.com/crmne/emery-bench/f191e18/charts/pareto_novelty_tax.svg)

### Per-Task Breakdown

![Final Owned Code (SLOC)](https://raw.githubusercontent.com/crmne/emery-bench/f191e18/charts/owned_code.svg)

![Agent Output Tokens](https://raw.githubusercontent.com/crmne/emery-bench/f191e18/charts/output_tokens.svg)

![Runtime Latency on Hidden Stress Workloads](https://raw.githubusercontent.com/crmne/emery-bench/f191e18/charts/runtime_speed.svg)

---

## Static Token Compression (Experiment 0)

Across 1,122 real `.ey` files in five Emery projects (`binari`, `emery_llm`, `publishing_assistant`, `music_emery`, `hx_proto_emery`), Emery source uses **23.6% fewer lexical tokens** and **23.5% fewer SLOC** than the equivalent `emery emit` Rust (`1,268,143` vs. `1,660,784` tokens). Full data in [results/token_audit.json](results/token_audit.json).

---

## Key Findings

1. **Emery sits alone in the "Fast & Concise" sweet spot.** Out of all 7 languages, Emery is the only one combining scripting-language code size (**127 SLOC**, smaller than TypeScript at 146, Blood at 180, Go at 194, and Rust at 201) with native zero-cost performance (**11.4 ms** on `logstats`, beating both Go at 12.4 ms and Blood at 14.1 ms; **2.6 ms** on `scheduler`, beating Go at 3.7 ms) and **12.1 MB** peak RSS (4x leaner than Python and Bun).
2. **Emery beats Go and Blood on agent turnaround time too.** Median active time was **130.7s** for Emery vs. **164.4s** for Go (-20.5%) and **182.5s** for Blood (-28.4%), right alongside Rust (125.6s) and TypeScript (128.8s).
3. **Brand-new languages pay a heavy novelty tax.** Blood (`v0.0.28`, with its official 18 KB `SKILL.md`) required **44% more input tokens** (619k vs. 429k), **22% more output tokens** (6,387 vs. 5,240), and **40% more active time** (182.5s vs. 130.7s) than Emery, while still producing Rust-sized code (180 SLOC).
4. **Honest caveat on input tokens.** Mainstream languages with zero skill overhead (Ruby, Python, Go, Rust, TypeScript) still use fewer *input* tokens (215k to 269k vs. Emery's 429k) because Emery loads `SKILL.md` and hits ~2 compile retries (mostly chained tuple indexing `a.1.0` and `mut` inference on `.push`).

---

## Methodology & Toolchains

- **Toolchains pinned in this run**:
  - `emery 0.1.0` (`emery emit` + `rustc --edition=2024 -O -C target-cpu=native` + [skills/emery/SKILL.md](skills/emery/SKILL.md))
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

# 2. Run the 7-language benchmark (Phase 1 + Phase 2)
ruby bin/run_bench.rb \
  --arms emery-skill,rust,go,blood,typescript,ruby,python \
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
