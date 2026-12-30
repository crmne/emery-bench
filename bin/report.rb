#!/usr/bin/env ruby
# frozen_string_literal: true

# Generate Markdown tables, JSON summary, and publication-grade SVG charts
# from results/runs.jsonl.
#
# Usage:
#   ruby bin/report.rb [--label LABEL] [--charts] [--out results/summary.md]

require "fileutils"
require "json"
require "optparse"

ROOT = File.expand_path("..", __dir__)
LEDGER = File.join(ROOT, "results", "runs.jsonl")
CHARTS_DIR = File.join(ROOT, "charts")

abort "No ledger found at #{LEDGER}" unless File.exist?(LEDGER)

opts = { label: nil, charts: false, out: nil }
OptionParser.new do |o|
  o.on("--label NAME") { |v| opts[:label] = v }
  o.on("--charts") { opts[:charts] = true }
  o.on("--out PATH") { |v| opts[:out] = v }
end.parse!

rows = File.readlines(LEDGER).map { |l| JSON.parse(l) }
rows.select! { |r| r["label"] == opts[:label] } if opts[:label]
abort "No matching runs in #{LEDGER}" if rows.empty?

ARM_ORDER = %w[emery-skill rust blood ruby emery rattle].freeze
ARM_LABELS = {
  "emery-skill" => "Emery",
  "emery" => "Emery (no skill)",
  "rust" => "Rust",
  "blood" => "Blood",
  "ruby" => "Ruby",
  "rattle" => "Rattle"
}.freeze
ARM_COLORS = {
  "emery-skill" => "#E11D48",
  "rust" => "#D97706",
  "blood" => "#7C3AED",
  "ruby" => "#0284C7",
  "emery" => "#FB7185",
  "rattle" => "#059669"
}.freeze

def median(vals)
  v = vals.compact.sort
  return nil if v.empty?
  mid = v.size / 2
  v.size.odd? ? v[mid] : ((v[mid - 1] + v[mid]) / 2.0)
end

def fmt(v, dec: 0)
  return "-" if v.nil?
  dec.zero? ? v.round.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse : format("%.#{dec}f", v)
end

arms = (ARM_ORDER & rows.map { |r| r["arm"] }.uniq)
tasks = %w[logstats scheduler expr].select { |t| rows.any? { |r| r["task"] == t } }

# Pair phase1 + phase2 per run_id for end-to-end totals
by_run = rows.group_by { |r| r["run_id"] }
run_totals = by_run.values.map do |pair|
  p1 = pair.find { |r| r["phase"] == "phase1" }
  p2 = pair.find { |r| r["phase"] == "phase2" }
  next unless p1
  {
    arm: p1["arm"],
    task: p1["task"],
    driver: p1["driver"],
    p1_pass: p1["passed"],
    p2_pass: p2 ? p2["passed"] : false,
    total_out: p1["output_tokens"].to_i + (p2 ? p2["output_tokens"].to_i : 0),
    total_in: (p1["input_tokens"].to_i + (p1["driver"] == "claude" ? p1["cache_read_tokens"].to_i + p1["cache_write_tokens"].to_i : 0)) +
              (p2 ? (p2["input_tokens"].to_i + (p2["driver"] == "claude" ? p2["cache_read_tokens"].to_i + p2["cache_write_tokens"].to_i : 0)) : 0),
    total_usd: (p1["notional_usd"] || p2&.dig("notional_usd")) ? (p1["notional_usd"].to_f + (p2 ? p2["notional_usd"].to_f : 0.0)) : nil,
    total_sec: p1["agent_seconds"].to_f + (p2 ? p2["agent_seconds"].to_f : 0.0),
    total_cfail: p1["compile_failures"].to_i + (p2 ? p2["compile_failures"].to_i : 0),
    final_sloc: (p2 || p1).dig("owned", "sloc"),
    final_tok: (p2 || p1).dig("owned", "lex_tokens"),
    run_ms: (p2 && p2["passed"] ? p2.dig("perf", "median_ms") : p1.dig("perf", "median_ms")),
    rss_mb: begin
      kb = (p2 && p2["passed"] ? p2.dig("perf", "peak_rss_kb") : p1.dig("perf", "peak_rss_kb"))
      kb ? (kb / 1024.0) : nil
    end
  }
end.compact

md = []
md << "# Benchmark Summary#{opts[:label] ? " (`#{opts[:label]}`)" : ""}"
md << ""
md << "Total recorded sessions: **#{rows.size}** (#{run_totals.size} end-to-end Phase 1 + Phase 2 runs across #{tasks.size} tasks)."
md << ""
md << "## Overall Comparison (Phase 1 + Phase 2 Combined Medians)"
md << ""
md << "| Language | P1 Pass | P2 Pass | Med Output Tok | Med Input Tok | Med Active Time | Med Compile Fails | Final Owned SLOC | Final Owned Tok | Med Peak RSS |"
md << "| --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"

overall_stats = {}
arms.each do |arm|
  rs = run_totals.select { |r| r[:arm] == arm }
  p1_ok = rs.count { |r| r[:p1_pass] }
  p2_ok = rs.count { |r| r[:p2_pass] }
  passed_rs = rs.select { |r| r[:p2_pass] }
  stat_pool = passed_rs.empty? ? rs : passed_rs

  st = {
    p1: "#{p1_ok}/#{rs.size}",
    p2: "#{p2_ok}/#{rs.size}",
    out: median(stat_pool.map { |r| r[:total_out] }),
    inp: median(stat_pool.map { |r| r[:total_in] }),
    sec: median(stat_pool.map { |r| r[:total_sec] }),
    cfail: median(rs.map { |r| r[:total_cfail] }),
    sloc: median(stat_pool.map { |r| r[:final_sloc] }),
    tok: median(stat_pool.map { |r| r[:final_tok] }),
    rss: median(stat_pool.map { |r| r[:rss_mb] })
  }
  overall_stats[arm] = st
  md << "| **#{ARM_LABELS[arm]}** | #{st[:p1]} | #{st[:p2]} | #{fmt(st[:out])} | #{fmt(st[:inp])} | #{fmt(st[:sec], dec: 1)}s | #{fmt(st[:cfail], dec: 1)} | #{fmt(st[:sloc])} | #{fmt(st[:tok])} | #{fmt(st[:rss], dec: 1)} MB |"
end

md << ""
md << "## Breakdown by Task (Phase 1 + Phase 2 Combined)"
md << ""
md << "| Task | Language | P1/P2 Pass | Med Out Tok | Med In Tok | Med Time | Owned SLOC | Owned Tok | Run (ms) | Peak RSS |"
md << "| --- | --- | ---: | ---: | ---: | ---: | ---: | ---: | ---: | ---: |"

task_stats = {}
tasks.each do |task|
  arms.each do |arm|
    rs = run_totals.select { |r| r[:task] == task && r[:arm] == arm }
    next if rs.empty?
    p1_ok = rs.count { |r| r[:p1_pass] }
    p2_ok = rs.count { |r| r[:p2_pass] }
    pool = rs.select { |r| r[:p2_pass] }
    pool = rs if pool.empty?
    st = {
      out: median(pool.map { |r| r[:total_out] }),
      inp: median(pool.map { |r| r[:total_in] }),
      sec: median(pool.map { |r| r[:total_sec] }),
      sloc: median(pool.map { |r| r[:final_sloc] }),
      tok: median(pool.map { |r| r[:final_tok] }),
      ms: median(pool.map { |r| r[:run_ms] }),
      rss: median(pool.map { |r| r[:rss_mb] })
    }
    task_stats[[task, arm]] = st
    md << "| `#{task}` | #{ARM_LABELS[arm]} | #{p1_ok}/#{p2_ok} of #{rs.size} | #{fmt(st[:out])} | #{fmt(st[:inp])} | #{fmt(st[:sec], dec: 1)}s | #{fmt(st[:sloc])} | #{fmt(st[:tok])} | #{fmt(st[:ms], dec: 1)} | #{fmt(st[:rss], dec: 1)} MB |"
  end
end

md_text = "#{md.join("\n")}\n"
puts md_text
if opts[:out]
  FileUtils.mkdir_p(File.dirname(opts[:out]))
  File.write(opts[:out], md_text)
end

def write_grouped_bar_svg(path, title, subtitle, tasks, arms, values_map, unit: "", dec: 0)
  w = 880
  h = 400
  pad_l = 70
  pad_r = 30
  pad_t = 78
  pad_b = 62
  plot_w = w - pad_l - pad_r
  plot_h = h - pad_t - pad_b

  all_vals = values_map.values.compact
  max_v = (all_vals.max || 1.0) * 1.15
  max_v = 1.0 if max_v <= 0

  group_w = plot_w.to_f / tasks.size
  bar_gap = 8
  inner_w = group_w * 0.72
  bar_w = (inner_w - bar_gap * (arms.size - 1)) / arms.size

  svg = []
  svg << %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{w} #{h}" width="#{w}" height="#{h}" style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; background: #ffffff;">)
  svg << %(<rect width="#{w}" height="#{h}" fill="#ffffff" rx="8"/>)
  svg << %(<text x="#{pad_l}" y="32" font-size="20" font-weight="700" fill="#0f172a">#{title}</text>)
  svg << %(<text x="#{pad_l}" y="52" font-size="13" fill="#475569">#{subtitle}</text>)

  # Legend
  lx = w - pad_r - arms.size * 92
  arms.each_with_index do |arm, i|
    x = lx + i * 92
    svg << %(<rect x="#{x}" y="20" width="12" height="12" rx="2" fill="#{ARM_COLORS[arm] || '#64748b'}"/>)
    svg << %(<text x="#{x + 18}" y="31" font-size="12" font-weight="600" fill="#1e293b">#{ARM_LABELS[arm]}</text>)
  end

  # Grid lines
  4.times do |i|
    frac = i / 3.0
    y = pad_t + plot_h * (1.0 - frac)
    val = max_v * frac
    svg << %(<line x1="#{pad_l}" y1="#{y.round(1)}" x2="#{w - pad_r}" y2="#{y.round(1)}" stroke="#e2e8f0" stroke-width="1"/>)
    lbl = dec.zero? ? val.round.to_s : format("%.#{dec}f", val)
    svg << %(<text x="#{pad_l - 10}" y="#{(y + 4).round(1)}" text-anchor="end" font-size="11" fill="#64748b">#{lbl}#{unit}</text>)
  end

  tasks.each_with_index do |task, ti|
    gx = pad_l + ti * group_w + (group_w - inner_w) / 2.0
    arms.each_with_index do |arm, ai|
      v = values_map[[task, arm]] || 0.0
      bh = (v / max_v) * plot_h
      bx = gx + ai * (bar_w + bar_gap)
      by = pad_t + plot_h - bh
      svg << %(<rect x="#{bx.round(1)}" y="#{by.round(1)}" width="#{bar_w.round(1)}" height="#{bh.round(1)}" rx="3" fill="#{ARM_COLORS[arm] || '#64748b'}"/>)
      lbl = dec.zero? ? v.round.to_s : format("%.#{dec}f", v)
      svg << %(<text x="#{(bx + bar_w / 2.0).round(1)}" y="#{(by - 6).round(1)}" text-anchor="middle" font-size="11" font-weight="600" fill="#0f172a">#{lbl}#{unit}</text>)
    end
    cx = pad_l + ti * group_w + group_w / 2.0
    svg << %(<text x="#{cx.round(1)}" y="#{h - 24}" text-anchor="middle" font-size="13" font-weight="600" fill="#1e293b">#{task}</text>)
  end

  svg << %(</svg>)
  FileUtils.mkdir_p(File.dirname(path))
  File.write(path, svg.join("\n") + "\n")
end

if opts[:charts]
  write_grouped_bar_svg(
    File.join(CHARTS_DIR, "owned_code.svg"),
    "Final Owned Code (SLOC, lower is better)",
    "Median non-blank, non-comment lines after Phase 1 + Phase 2",
    tasks, arms,
    task_stats.transform_values { |v| v[:sloc] }
  )
  write_grouped_bar_svg(
    File.join(CHARTS_DIR, "output_tokens.svg"),
    "Agent Output Tokens (Phase 1 + Phase 2, lower is better)",
    "Median tokens generated by the coding agent across both phases",
    tasks, arms,
    task_stats.transform_values { |v| v[:out] }
  )
  write_grouped_bar_svg(
    File.join(CHARTS_DIR, "runtime_speed.svg"),
    "Runtime Latency on Hidden Stress Workloads (ms, lower is better)",
    "Median execution time (logstats: 30k lines, scheduler: 2k DAG, expr: 10k evals)",
    tasks, arms,
    task_stats.transform_values { |v| v[:ms] },
    unit: "ms", dec: 1
  )
  puts "Generated SVG charts in #{CHARTS_DIR}/"
end
