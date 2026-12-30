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

ARM_ORDER = %w[emery-skill rust go blood typescript ruby python emery rattle].freeze
ARM_LABELS = {
  "emery-skill" => "Emery",
  "emery" => "Emery (no skill)",
  "rust" => "Rust",
  "go" => "Go",
  "blood" => "Blood",
  "typescript" => "TypeScript",
  "ruby" => "Ruby",
  "python" => "Python",
  "rattle" => "Rattle"
}.freeze
ARM_COLORS = {
  "emery-skill" => "#E11D48",
  "rust" => "#D97706",
  "go" => "#06B6D4",
  "blood" => "#7C3AED",
  "typescript" => "#2563EB",
  "ruby" => "#DC2626",
  "python" => "#16A34A",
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
tasks = %w[logstats scheduler expr kvstore].select { |t| rows.any? { |r| r["task"] == t } }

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

def pareto_frontier_max(points)
  # Higher x and higher y are both better (up and to the right).
  # A point is non-dominated if no other point has x >= px and y >= py with at least one strict >.
  non_dom = points.select do |p|
    points.none? { |q| q != p && q[:x] >= p[:x] && q[:y] >= p[:y] && (q[:x] > p[:x] || q[:y] > p[:y]) }
  end
  non_dom.sort_by { |p| [p[:x], -p[:y]] }
end

def xml_esc(str)
  str.to_s.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;")
end

def write_pareto_svg(path, title, subtitle, x_label, y_label, points, quadrants:, x_log: true, x_unit: "x", y_unit: "x")
  w = 900
  h = 490
  pad_l = 86
  pad_r = 56
  pad_t = 76
  pad_b = 72
  plot_w = w - pad_l - pad_r
  plot_h = h - pad_t - pad_b

  xs = points.map { |p| p[:x] }
  ys = points.map { |p| p[:y] }

  if x_log
    min_x = [xs.min * 0.78, 0.8].min
    max_x = xs.max * 1.45
    tx = ->(v) { pad_l + ((Math.log10(v) - Math.log10(min_x)) / (Math.log10(max_x) - Math.log10(min_x))) * plot_w }
    mid_x_val = Math.sqrt(min_x * max_x)
    x_ticks = [1.0, 2.0, 5.0, 10.0, 15.0, 20.0].select { |v| v >= min_x && v <= max_x }
  else
    min_x = [xs.min * 0.82, 0.5].min
    max_x = xs.max * 1.18
    tx = ->(v) { pad_l + ((v - min_x) / (max_x - min_x)) * plot_w }
    mid_x_val = (min_x + max_x) / 2.0
    x_ticks = 5.times.map { |i| min_x + (max_x - min_x) * i / 4.0 }
  end

  min_y = [ys.min * 0.82, 0.5].min
  max_y = ys.max * 1.18
  ty = ->(v) { pad_t + plot_h - ((v - min_y) / (max_y - min_y)) * plot_h }
  mid_y_val = (min_y + max_y) / 2.0

  qx = tx.call(mid_x_val)
  qy = ty.call(mid_y_val)

  frontier = pareto_frontier_max(points)
  frontier_arms = frontier.map { |p| p[:arm] }

  svg = []
  svg << %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{w} #{h}" width="#{w}" height="#{h}" style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; background: #ffffff;">)
  svg << %(<rect width="#{w}" height="#{h}" fill="#ffffff" rx="8"/>)
  svg << %(<text x="#{pad_l}" y="32" font-size="20" font-weight="700" fill="#0f172a">#{xml_esc(title)}</text>)
  svg << %(<text x="#{pad_l}" y="52" font-size="13" fill="#475569">#{xml_esc(subtitle)}</text>)

  # Plot area & subtle green tint on Top-Right Sweet Spot quadrant
  svg << %(<rect x="#{pad_l}" y="#{pad_t}" width="#{plot_w}" height="#{plot_h}" fill="#f8fafc" stroke="#cbd5e1" stroke-width="1"/>)
  svg << %(<rect x="#{qx.round(1)}" y="#{pad_t}" width="#{(pad_l + plot_w - qx).round(1)}" height="#{(qy - pad_t).round(1)}" fill="#ecfdf5" fill-opacity="0.7"/>)

  # Grid lines (Y)
  5.times do |i|
    frac = i / 4.0
    val = min_y + (max_y - min_y) * frac
    y = ty.call(val)
    svg << %(<line x1="#{pad_l}" y1="#{y.round(1)}" x2="#{pad_l + plot_w}" y2="#{y.round(1)}" stroke="#e2e8f0" stroke-width="1"/>)
    svg << %(<text x="#{pad_l - 10}" y="#{(y + 4).round(1)}" text-anchor="end" font-size="11" fill="#64748b">#{format('%.2f', val)}#{xml_esc(y_unit)}</text>)
  end

  # Grid lines (X)
  x_ticks.each do |val|
    x = tx.call(val)
    svg << %(<line x1="#{x.round(1)}" y1="#{pad_t}" x2="#{x.round(1)}" y2="#{pad_t + plot_h}" stroke="#e2e8f0" stroke-width="1"/>)
    lbl = (val - val.round).abs < 0.05 ? val.round.to_s : format("%.1f", val)
    svg << %(<text x="#{x.round(1)}" y="#{pad_t + plot_h + 20}" text-anchor="middle" font-size="11" fill="#64748b">#{lbl}#{xml_esc(x_unit)}</text>)
  end

  # Quadrant divider crosshairs
  svg << %(<line x1="#{qx.round(1)}" y1="#{pad_t}" x2="#{qx.round(1)}" y2="#{pad_t + plot_h}" stroke="#94a3b8" stroke-width="1.2" stroke-dasharray="4,4"/>)
  svg << %(<line x1="#{pad_l}" y1="#{qy.round(1)}" x2="#{pad_l + plot_w}" y2="#{qy.round(1)}" stroke="#94a3b8" stroke-width="1.2" stroke-dasharray="4,4"/>)

  # Quadrant corner labels
  svg << %(<text x="#{pad_l + 12}" y="#{pad_t + 20}" font-size="11" font-weight="600" fill="#64748b">#{xml_esc(quadrants[:tl])}</text>)
  svg << %(<text x="#{pad_l + plot_w - 12}" y="#{pad_t + 20}" text-anchor="end" font-size="12" font-weight="700" fill="#047857">#{xml_esc(quadrants[:tr])} ↗</text>)
  svg << %(<text x="#{pad_l + 12}" y="#{pad_t + plot_h - 10}" font-size="11" font-weight="600" fill="#94a3b8">#{xml_esc(quadrants[:bl])}</text>)
  svg << %(<text x="#{pad_l + plot_w - 12}" y="#{pad_t + plot_h - 10}" text-anchor="end" font-size="11" font-weight="600" fill="#64748b">#{xml_esc(quadrants[:br])}</text>)

  # Axis titles
  svg << %(<text x="#{(pad_l + plot_w / 2.0).round(1)}" y="#{h - 18}" text-anchor="middle" font-size="13" font-weight="600" fill="#1e293b">#{xml_esc(x_label)}</text>)
  svg << %(<text x="22" y="#{(pad_t + plot_h / 2.0).round(1)}" text-anchor="middle" font-size="13" font-weight="600" fill="#1e293b" transform="rotate(-90 22 #{(pad_t + plot_h / 2.0).round(1)})">#{xml_esc(y_label)}</text>)

  # Pareto frontier polyline
  if frontier.size >= 2
    line_pts = frontier.map { |p| "#{tx.call(p[:x]).round(1)},#{ty.call(p[:y]).round(1)}" }.join(" ")
    svg << %(<polyline points="#{line_pts}" fill="none" stroke="#0f172a" stroke-width="2" stroke-dasharray="6,4"/>)
    p0 = frontier[0]
    p1 = frontier[1]
    mx = (tx.call(p0[:x]) + tx.call(p1[:x])) / 2.0
    my = (ty.call(p0[:y]) + ty.call(p1[:y])) / 2.0 - 12
    svg << %(<text x="#{mx.round(1)}" y="#{my.round(1)}" text-anchor="middle" font-size="11" font-weight="600" fill="#334155">Pareto frontier</text>)
  end

  # Plot points with non-overlapping label offsets
  offsets = {
    "ruby" => [14, -12],
    "python" => [14, 18],
    "typescript" => [14, -12],
    "go" => [-14, -16],
    "emery-skill" => [-14, -14],
    "blood" => [-14, 20],
    "rust" => [14, 8]
  }
  points.each do |p|
    cx = tx.call(p[:x])
    cy = ty.call(p[:y])
    col = ARM_COLORS[p[:arm]] || "#64748b"
    on_f = frontier_arms.include?(p[:arm])

    svg << %(<circle cx="#{cx.round(1)}" cy="#{cy.round(1)}" r="#{on_f ? 9 : 7}" fill="#{col}" stroke="#ffffff" stroke-width="2.5"/>)
    if on_f
      svg << %(<circle cx="#{cx.round(1)}" cy="#{cy.round(1)}" r="12" fill="none" stroke="#{col}" stroke-width="1.5" stroke-opacity="0.45"/>)
    end

    dx, dy = offsets[p[:arm]] || [12, -10]
    # Keep labels inside plot box
    if cx + dx > pad_l + plot_w - 90 && dx > 0
      dx = -14
    elsif cx + dx < pad_l + 90 && dx < 0
      dx = 14
    end
    anchor = dx < 0 ? "end" : "start"
    tag = on_f ? "" : " (dominated)"
    svg << %(<text x="#{(cx + dx).round(1)}" y="#{(cy + dy).round(1)}" text-anchor="#{anchor}" font-size="13" font-weight="700" fill="#0f172a">#{ARM_LABELS[p[:arm]]}#{tag}</text>)
    svg << %(<text x="#{(cx + dx).round(1)}" y="#{(cy + dy + 15).round(1)}" text-anchor="#{anchor}" font-size="11" fill="#475569">#{p[:detail]}</text>)
  end

  svg << %(</svg>)
  FileUtils.mkdir_p(File.dirname(path))
  File.write(path, svg.join("\n") + "\n")
end

if opts[:charts]
  # Compute runtime speedup vs Ruby (geometric mean across tasks; higher = faster = right)
  geomean_speedup = {}
  arms.each do |arm|
    ratios = tasks.map do |task|
      ruby_ms = task_stats.dig([task, "ruby"], :ms)
      arm_ms = task_stats.dig([task, arm], :ms)
      (ruby_ms && arm_ms && arm_ms > 0) ? (ruby_ms / arm_ms) : nil
    end.compact
    next if ratios.empty?
    geomean_speedup[arm] = Math.exp(ratios.map { |r| Math.log(r) }.sum / ratios.size)
  end

  rust_sloc = overall_stats.dig("rust", :sloc).to_f
  rust_out = overall_stats.dig("rust", :out).to_f
  ruby_rss = overall_stats.dig("ruby", :rss).to_f
  blood_in = overall_stats.dig("blood", :inp).to_f
  blood_sec = overall_stats.dig("blood", :sec).to_f

  pareto_code_pts = arms.map do |arm|
    next unless geomean_speedup[arm] && overall_stats.dig(arm, :sloc) && rust_sloc > 0
    sloc = overall_stats[arm][:sloc]
    eff = rust_sloc / sloc.to_f
    { arm: arm, x: geomean_speedup[arm], y: eff, detail: "#{format('%.1fx', geomean_speedup[arm])} speed, #{sloc.round} SLOC" }
  end.compact

  pareto_tok_pts = arms.map do |arm|
    next unless geomean_speedup[arm] && overall_stats.dig(arm, :out) && rust_out > 0
    out_t = overall_stats[arm][:out]
    eff = rust_out / out_t.to_f
    { arm: arm, x: geomean_speedup[arm], y: eff, detail: "#{format('%.1fx', geomean_speedup[arm])} speed, #{fmt(out_t)} tok" }
  end.compact

  pareto_ergo_pts = arms.map do |arm|
    next unless overall_stats.dig(arm, :sloc) && overall_stats.dig(arm, :out) && rust_sloc > 0 && rust_out > 0
    sloc = overall_stats[arm][:sloc]
    out_t = overall_stats[arm][:out]
    { arm: arm, x: rust_sloc / sloc.to_f, y: rust_out / out_t.to_f, detail: "#{sloc.round} SLOC, #{fmt(out_t)} tok" }
  end.compact

  pareto_prod_pts = arms.map do |arm|
    next unless geomean_speedup[arm] && overall_stats.dig(arm, :rss) && ruby_rss > 0
    rss = overall_stats[arm][:rss]
    { arm: arm, x: geomean_speedup[arm], y: ruby_rss / rss.to_f, detail: "#{format('%.1fx', geomean_speedup[arm])} speed, #{format('%.1f', rss)} MB" }
  end.compact

  pareto_novelty_pts = arms.map do |arm|
    next unless overall_stats.dig(arm, :sec) && overall_stats.dig(arm, :inp) && blood_sec > 0 && blood_in > 0
    sec = overall_stats[arm][:sec]
    inp = overall_stats[arm][:inp]
    { arm: arm, x: blood_sec / sec.to_f, y: blood_in / inp.to_f, detail: "#{sec.round}s, #{(inp / 1000.0).round}k in tok" }
  end.compact

  write_pareto_svg(
    File.join(CHARTS_DIR, "pareto_code_vs_speed.svg"),
    "Quadrant 1: Code Conciseness vs. Runtime Speed",
    "Runtime speedup over Ruby (log X) vs. code conciseness relative to Rust (Y, #{rows.size} sessions)",
    "Runtime Speedup vs. Ruby (higher = faster, log scale)",
    "Code Conciseness vs. Rust (Rust SLOC / Owned SLOC)",
    pareto_code_pts,
    quadrants: { tl: "Concise but Slow", tr: "Fast & Concise (Sweet Spot)", bl: "Slow & Verbose", br: "Fast but Verbose" },
    x_log: true, x_unit: "x", y_unit: "x"
  )

  write_pareto_svg(
    File.join(CHARTS_DIR, "pareto_tokens_vs_speed.svg"),
    "Quadrant 2: Token Efficiency vs. Runtime Speed",
    "Runtime speedup over Ruby (log X) vs. output token efficiency relative to Rust (Y, #{rows.size} sessions)",
    "Runtime Speedup vs. Ruby (higher = faster, log scale)",
    "Output Token Efficiency vs. Rust (higher = fewer tokens)",
    pareto_tok_pts,
    quadrants: { tl: "Cheap to Generate, Slow to Run", tr: "Fast & Token-Efficient", bl: "Expensive & Slow", br: "Fast but Token-Heavy" },
    x_log: true, x_unit: "x", y_unit: "x"
  )

  write_pareto_svg(
    File.join(CHARTS_DIR, "pareto_tokens_vs_code.svg"),
    "Quadrant 3: Agent Tokens vs. Owned Code Size",
    "Code conciseness vs. Rust (X) vs. output token efficiency vs. Rust (Y, #{rows.size} sessions)",
    "Code Conciseness vs. Rust (Rust SLOC / Owned SLOC)",
    "Output Token Efficiency vs. Rust (higher = fewer tokens)",
    pareto_ergo_pts,
    quadrants: { tl: "Cheap to Write, Larger Code", tr: "Small Code & Few Tokens", bl: "Verbose & Token-Heavy", br: "Small Code, Token-Heavy" },
    x_log: false, x_unit: "x", y_unit: "x"
  )

  write_pareto_svg(
    File.join(CHARTS_DIR, "pareto_speed_vs_memory.svg"),
    "Quadrant 4: Production Runtime Speed vs. Memory Efficiency",
    "Runtime speedup over Ruby (log X) vs. peak RSS efficiency over Ruby (Y, #{rows.size} sessions)",
    "Runtime Speedup vs. Ruby (higher = faster, log scale)",
    "Memory Efficiency vs. Ruby (Ruby RSS / Peak RSS)",
    pareto_prod_pts,
    quadrants: { tl: "Lean Memory, Slower", tr: "Fast & Lean (Zero-Cost Native)", bl: "Heavy Runtime (VM / GC)", br: "Fast but Memory-Heavy" },
    x_log: true, x_unit: "x", y_unit: "x"
  )

  write_pareto_svg(
    File.join(CHARTS_DIR, "pareto_novelty_tax.svg"),
    "Quadrant 5: The Novelty Tax (Agent Turnaround vs. Input Tokens)",
    "Agent completion speed vs. Blood (X) vs. input token efficiency vs. Blood (Y, #{rows.size} sessions)",
    "Agent Turnaround Speed vs. Blood (higher = faster)",
    "Input Token Efficiency vs. Blood (higher = lower context tax)",
    pareto_novelty_pts,
    quadrants: { tl: "Low Context Tax, Slower Loop", tr: "Zero/Low Novelty Tax", bl: "High Novelty Tax", br: "Fast Loop, High Context Tax" },
    x_log: false, x_unit: "x", y_unit: "x"
  )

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
  puts "Generated SVG charts (including 2D Pareto frontier plots) in #{CHARTS_DIR}/"
end
