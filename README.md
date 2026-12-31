# emery-bench

What is the best programming language for coding agents?

I built `emery-bench` to test a simple thesis: a language that writes like Ruby and compiles directly to Rust should let coding agents produce smaller, cheaper code without giving up native speed or memory safety. To check whether that actually holds up, I ran **210 live coding-agent sessions** across **7 languages** ([Emery](https://emery-lang.org), Rust, Go, [Blood](https://github.com/anomalyco/blood), TypeScript on Bun, Ruby 4.1 with YJIT, and Python 3.14) and **3 frontier agents** (Codex, Claude Code, and Antigravity) on identical specs, hidden test suites, and stress workloads.

Every run is logged in [results/runs.jsonl](results/runs.jsonl) with token counts, active wall-clock time, compile failures, final owned SLOC, and quiet sequential runtime and peak RSS measurements. Nothing is cherry-picked.

## The Results at a Glance

All five quadrant plots below put **better up and to the right**. The solid black line is the Pareto frontier (no other language is better on both axes). Dashed lines mark the midpoint of each axis.

### 1. Lines of Code vs. Runtime Speed

![Lines of Code vs. Runtime Speed](https://raw.githubusercontent.com/crmne/emery-bench/0556870/charts/pareto_code_vs_speed.svg)

Emery lands alone in the top-right quadrant: **142 median SLOC** at **5.1 ms** geometric-mean runtime. That is within 10 lines of Ruby (`132`) and Python (`134`), smaller than TypeScript (`154`), and 33% to 37% smaller than Rust (`213`), Blood (`217`), and Go (`226`), while running at native Rust speed (14x faster than Ruby, 15x faster than Python, and 5x faster than Bun).

### 2. Agent Output Tokens vs. Runtime Speed

![Agent Output Tokens vs. Runtime Speed](https://raw.githubusercontent.com/crmne/emery-bench/0556870/charts/pareto_tokens_vs_speed.svg)

Output tokens are what you pay for most directly when an agent writes code. Across all 210 sessions, Emery uses **4,981 median output tokens** across Phase 1 and Phase 2 combined, beating Go (`5,055`), Rust (`5,492`), and Blood (`6,471`) while keeping `0.0` median compile failures (compared to `2.0` for Blood).

### 3. Peak Memory vs. Runtime Speed

![Peak Memory vs. Runtime Speed](https://raw.githubusercontent.com/crmne/emery-bench/0556870/charts/pareto_speed_vs_memory.svg)

All four native compiled languages cluster tightly at **12.0 to 12.1 MB peak RSS** (the inset zooms into that cluster), roughly 4x leaner than TypeScript/Bun (`46.9 MB`) and Python (`49.1 MB`).

### 4. Output Tokens vs. Lines of Code, and the Novelty Tax

![Agent Output Tokens vs. Lines of Code](https://raw.githubusercontent.com/crmne/emery-bench/0556870/charts/pareto_tokens_vs_code.svg)

![Agent Active Time vs. Total Input Tokens](https://raw.githubusercontent.com/crmne/emery-bench/0556870/charts/pareto_novelty_tax.svg)

The fifth chart shows the real cost of a new language that is not yet in model pretraining weights. Both Emery (`370k` input tokens) and Blood (`589k` input tokens) carry a novelty tax compared to mainstream languages (`195k` to `259k`) because the agent has to read a language skill file (`SKILL.md`) before writing code. Because Emery's syntax mirrors Ruby and Rust, its skill file is only 3.5 KB, cutting the input-token penalty by 37% compared to Blood and eliminating Blood's compile-retry loop.

### 5. Per-Task Breakdown

![Final Owned Code (SLOC)](https://raw.githubusercontent.com/crmne/emery-bench/0556870/charts/owned_code.svg)

![Agent Output Tokens](https://raw.githubusercontent.com/crmne/emery-bench/0556870/charts/output_tokens.svg)

![Runtime Latency on Hidden Stress Workloads](https://raw.githubusercontent.com/crmne/emery-bench/0556870/charts/runtime_speed.svg)

---

## Full Numbers (210 Sessions, 105 End-to-End Runs)

Each task has two phases:
- **Phase 1**: Build a standard-library-only CLI from scratch against a hidden test suite.
- **Phase 2**: A fresh agent session (no prior conversation) inherits the surviving codebase and implements a non-trivial feature change plus regression checks.

Every single run across all 7 languages and 3 agents passed both Phase 1 and Phase 2 (105/105 end-to-end).

### Combined Medians (Codex + Claude Code + Antigravity)

| Language | Pass | Med Output Tok | Med Input Tok | Med Active Time | Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery** | 15/15 | **4,981** | 370,007 | 150.0s | **0.0** | **142** | **1,269** | **12.1 MB** |
| **Rust** | 15/15 | 5,492 | 259,400 | 129.3s | 0.0 | 213 | 1,790 | 12.1 MB |
| **Go** | 15/15 | 5,055 | 226,671 | 162.8s | 0.0 | 226 | 1,707 | 12.1 MB |
| **Blood** | 15/15 | 6,471 | 588,964 | 189.4s | 2.0 | 217 | 2,067 | 12.1 MB |
| **TypeScript (Bun)** | 15/15 | 4,452 | 219,338 | 135.3s | 0.0 | 154 | 1,558 | 46.9 MB |
| **Ruby (4.1 +YJIT)** | 15/15 | 3,779 | 195,106 | 95.9s | 0.0 | 132 | 906 | 19.3 MB |
| **Python (3.14)** | 15/15 | 4,752 | 219,466 | 117.9s | 0.0 | 134 | 1,054 | 49.1 MB |

### Breakdown by Task (5 Blocks per Language: 3 Codex, 1 Claude Code, 1 Antigravity)

| Task | Language | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |
| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| `logstats` (30k lines) | **Emery** | **4,888** | 355,381 | 149.5s | **142** | **1,180** | **10.0** | 12.1 MB |
| `logstats` (30k lines) | Rust | 5,492 | 259,400 | 129.3s | 199 | 1,693 | 10.7 | 12.1 MB |
| `logstats` (30k lines) | Go | 4,701 | 220,368 | 132.0s | 187 | 1,249 | 12.0 | 12.1 MB |
| `logstats` (30k lines) | Blood | 6,932 | 656,737 | 194.9s | 178 | 1,734 | 13.8 | 12.1 MB |
| `logstats` (30k lines) | TypeScript | 3,858 | 198,763 | 122.3s | 124 | 1,284 | 44.2 | 52.2 MB |
| `logstats` (30k lines) | Ruby | 3,081 | 215,476 | 89.6s | 85 | 667 | 86.7 | 19.3 MB |
| `logstats` (30k lines) | Python | 3,733 | 219,466 | 114.0s | 113 | 778 | 74.8 | 49.1 MB |
| `scheduler` (2k DAG) | **Emery** | **4,981** | 381,620 | 150.0s | **125** | **1,176** | **2.2** | 12.1 MB |
| `scheduler` (2k DAG) | Rust | 5,074 | 221,446 | 111.5s | 189 | 1,542 | 1.7 | 12.1 MB |
| `scheduler` (2k DAG) | Go | 4,713 | 226,671 | 166.1s | 194 | 1,586 | 3.6 | 12.0 MB |
| `scheduler` (2k DAG) | Blood | 6,471 | 607,103 | 176.4s | 127 | 1,352 | 1.9 | 12.1 MB |
| `scheduler` (2k DAG) | TypeScript | 3,786 | 198,428 | 124.7s | 145 | 1,490 | 11.6 | 34.8 MB |
| `scheduler` (2k DAG) | Ruby | 3,881 | 195,106 | 92.3s | 120 | 880 | 35.8 | 17.9 MB |
| `scheduler` (2k DAG) | Python | 4,238 | 198,669 | 100.2s | 102 | 741 | 43.0 | 49.5 MB |
| `expr` (10k evals) | **Emery** | 7,918 | 381,789 | **157.7s** | **227** | **2,003** | **6.2** | 12.1 MB |
| `expr` (10k evals) | Rust | 6,101 | 274,228 | 158.5s | 278 | 2,136 | 7.3 | 12.0 MB |
| `expr` (10k evals) | Go | 5,576 | 297,065 | 168.2s | 295 | 1,769 | 8.1 | 12.1 MB |
| `expr` (10k evals) | Blood | 6,390 | 521,862 | 188.6s | 252 | 2,122 | 4.4 | 12.1 MB |
| `expr` (10k evals) | TypeScript | 5,446 | 269,403 | 155.4s | 171 | 1,664 | 31.5 | 46.9 MB |
| `expr` (10k evals) | Ruby | 3,779 | 178,736 | 103.0s | 166 | 1,113 | 124.0 | 20.3 MB |
| `expr` (10k evals) | Python | 4,965 | 230,165 | 156.5s | 194 | 1,431 | 133.5 | 48.9 MB |

Per-agent breakdown files: [results/summary-codex.md](results/summary-codex.md) (126 sessions), [results/summary-claude.md](results/summary-claude.md) (42 sessions), and [results/summary-agy.md](results/summary-agy.md) (42 sessions).

### Per-Agent Highlights (Latest Emery `70597a9a`)

On **Claude Code**, Emery `70597a9a` produced **94 median SLOC** (smaller than Ruby `132` and Python `134`), finished in **64.5s** active time (faster than Rust `78.2s`, Go `75.7s`, and Blood `130.7s`), and was **#1 fastest on every task** (`4.8 ms` / `1.6 ms` / `3.6 ms`):

| Language (Claude Code, 42 sessions) | Med Out Tok | Med Time | Owned SLOC | `logstats` | `scheduler` | `expr` | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery (`70597a9a`)** | 7,711 | **64.5s** | **94** | **4.8 ms** | **1.6 ms** | **3.6 ms** | **12.1 MB** |
| Rust | 6,559 | 78.2s | 166 | 8.8 ms | 1.6 ms | 4.3 ms | 12.0 MB |
| Go | 6,879 | 75.7s | 226 | 12.7 ms | 3.5 ms | 3.8 ms | 11.9 MB |
| Blood | 12,850 | 130.7s | 235 | 9.7 ms | 1.8 ms | 3.7 ms | 12.1 MB |
| TypeScript (Bun) | 7,219 | 70.4s | 154 | 44.2 ms | 17.8 ms | 37.2 ms | 51.5 MB |
| Ruby | 6,379 | 58.2s | 132 | 96.4 ms | 39.0 ms | 190.6 ms | 19.7 MB |
| Python | 5,565 | 79.8s | 134 | 77.3 ms | 36.0 ms | 147.8 ms | 49.1 MB |

On **Antigravity (`agy`)**, Emery beat Rust on both output tokens (`19,420` vs. `20,242`) and code size (`225` vs. `300` SLOC), and beat Blood by 28% on output tokens and 47% on code size:

| Language (Antigravity, 42 sessions) | Med Out Tok | Med In Tok | Med Time | Owned SLOC | `logstats` | `scheduler` | `expr` | Peak RSS |
| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| **Emery (`70597a9a`)** | **19,420** | 78,583 | 174.4s | **225** | **5.3 ms** | **2.2 ms** | **8.0 ms** | **12.1 MB** |
| Rust | 20,242 | 65,328 | 149.0s | 300 | 4.1 ms | 1.6 ms | 8.3 ms | 12.1 MB |
| Go | 19,406 | 74,052 | 151.8s | 649 | 10.6 ms | 2.4 ms | 10.3 ms | 12.1 MB |
| Blood | 26,994 | 103,930 | 233.8s | 422 | 8.4 ms | 1.5 ms | 4.8 ms | 12.1 MB |
| TypeScript (Bun) | 19,344 | 65,124 | 146.2s | 375 | 33.5 ms | 13.6 ms | 27.0 ms | 55.3 MB |
| Ruby | 15,158 | 54,203 | 150.2s | 214 | 62.9 ms | 30.8 ms | 122.2 ms | 19.3 MB |
| Python | 16,874 | 57,036 | 122.2s | 194 | 49.4 ms | 28.7 ms | 133.9 ms | 49.5 MB |

---

## What Agent-Written Emery Looks Like

Numbers are easier to trust when you can read the actual output. Here is an excerpt from the 98-SLOC `logstats` CLI written by Claude Code in Emery (zero-copy `Record<'a>`, zero `mut` annotations, **4.72 ms** on 30,000 log lines, `12.1 MB` RSS):

```ruby
require std::collections::BTreeMap

struct Record<'a>
  service: &'a str
  path: &'a str
  status: u64
  ms: u64
end

def parse<'a>(line: &'a str) -> Option<Record<'a>>
  fields: Vec<(&str, &str)> = []
  for token in line.split_whitespace()
    key, value = token.split_once('=')?
    return None if fields.iter().any?(|f| f.0 == key)
    fields.push((key, value))
  end
  get = ->(name: &str) { fields.iter().find(|f| f.0 == name).map(|f| f.1).filter(|v| !v.is_empty()) }
  service = get("service")?
  path = get("path")?
  status = number(get("status")?)?
  ms = number(get("ms")?)?
  return None unless (100..=599).contains(&status)
  Some(Record { service: service, path: path, status: status, ms: ms })
end

def percentile(sorted: &[u64], p: usize) -> u64 = sorted[(p * sorted.len() + 99) / 100 - 1]
```

Emery translates this directly to Rust with no runtime, no garbage collector, and no hidden clones, then hands the emitted `.rs` file to `rustc`.

---

## Static Token Compression (Experiment 0)

Before running live agents, I measured lexical token compression across **1,122 real `.ey` files** from five Emery codebases (`binari`, `emery_llm`, `publishing_assistant`, `music_emery`, `hx_proto_emery`). Compared to the equivalent `emery emit` Rust output, Emery source uses **23.6% fewer lexical tokens** (`1,268,143` vs. `1,660,784`) and **23.5% fewer SLOC**. Full per-project numbers are in [results/token_audit.json](results/token_audit.json).

---

## Caveats and Methodology Notes

If you are reading this from Hacker News, here are the parts I would scrutinize first:

1. **Same CPU flags across compiled languages (`-C target-cpu=native`)**: Blood enables `BLOOD_CPU=native` by default in release builds, while `rustc -O` targets generic x86-64. To make the runtime comparison fair, both Rust and Emery compile with `rustc --edition=2024 -O -C target-cpu=native`.
2. **Quiet sequential performance pass**: Agent sessions run with `--jobs 4`, which causes CPU contention during the build/test loop. Every runtime and RSS number in the tables and charts comes from [bin/measure_perf.rb](bin/measure_perf.rb), which re-times each saved Phase 2 binary sequentially on an idle CPU (5 iterations, taking the median wall time and child `ru_maxrss`).
3. **Why Emery's input tokens are higher than Rust/Go**: Models already know Rust, Go, Ruby, Python, and TypeScript from pretraining. For Emery and Blood, the harness provides a concise `SKILL.md` reference in the workspace ([skills/emery/SKILL.md](skills/emery/SKILL.md) at 3.5 KB; [skills/blood/SKILL.md](skills/blood/SKILL.md) at 4.5 KB). Reading that file adds input tokens on Turn 1.
4. **Codex compiler revision**: Codex hit its ChatGPT usage cap on Dec 31 before re-running Emery on commit `70597a9a`, so Codex's Emery blocks use the previous compiler revision (`da997d1d`), while Claude Code and Antigravity use `70597a9a`. Both revisions are recorded in [results/runs.jsonl](results/runs.jsonl).
5. **Oracle rounding fix on `logstats`**: On `v1-codex` `logstats` block 3, all 7 languages implemented half-up rounding (`395.25 -> 395.3`) as specified in `change.md`, while the initial `oracle.rb` used Ruby's `format("%.1f")` (half-to-even `395.2`). We fixed `tasks/logstats/oracle.rb` to exact integer half-up rounding and re-scored all saved Phase 2 binaries without re-running any agent.
6. **Where is Rattle?**: `anthropics/rattle` is configured in [arms.yml](arms.yml) with an extracted [skills/rattle/SKILL.md](skills/rattle/SKILL.md), but ships no prebuilt binaries and requires a 4 to 6 hour self-hosting bootstrap on x86-64 Linux (AVX2, 32 GiB RAM, Bazelisk). Pass `--rattle /path/to/rattle` or set `RATTLE_BIN` to include it.
7. **Held-out task (`kvstore`)**: In addition to the 3 core tasks (`logstats`, `scheduler`, `expr`), we ran a 14-session held-out WAL key-value store task (`kvstore`) across all 7 languages on Codex (14/14 passed; Emery hit 181 SLOC, 12.2 MB RSS). All rows are preserved in [results/runs.jsonl](results/runs.jsonl).

### Pinned Toolchains

- **Agents**: `codex-cli 0.180.0`, `claude 2.1.358`, `agy` (Antigravity CLI)
- **Emery**: `0.1.0` (`70597a9a` / `da997d1d`, `emery emit` + `rustc --edition=2024 -O -C target-cpu=native`)
- **Rust**: `rustc 1.101.0` (`--edition=2024 -O -C target-cpu=native`)
- **Go**: `1.27.5` (`go build -o solution .`)
- **Blood**: `0.0.28` (`#de7e0ab5`, SHA256-verified Linux x86_64 release, `blood build --release`)
- **TypeScript**: `bun 1.4.2` (`bun build main.ts --outfile solution.js --target bun`)
- **Ruby**: `4.1.0 +PRISM` (`ruby --yjit`)
- **Python**: `3.14.10` (`python3`)

---

## Reproduce

```sh
# 1. Install pinned Blood (v0.0.28 + SHA256 check) and verify toolchains
ruby bin/setup_toolchains.rb --install-blood --emery /path/to/emery

# 2. Run the 7-language benchmark (driver: codex, claude, or agy)
ruby bin/run_bench.rb \
  --arms emery-skill,rust,go,blood,typescript,ruby,python \
  --tasks logstats,scheduler,expr \
  --blocks 1 --phase2 --jobs 4 \
  --seed 20261231 --eval-seed 5000 \
  --driver agy --label my-run \
  --emery /path/to/emery

# 3. Re-time all passing Phase 2 binaries sequentially on an idle CPU
ruby bin/measure_perf.rb --label my-run --emery /path/to/emery

# 4. Generate Markdown tables and SVG charts
ruby bin/report.rb --label my-run --charts --out results/summary.md
```

## License

MIT. See [LICENSE](LICENSE).
