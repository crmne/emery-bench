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

opts = { label: nil, charts: false, out: nil, tasks: nil, emery_labels: nil, other_labels: nil }
OptionParser.new do |o|
  o.on("--label NAME") { |v| opts[:label] = v }
  o.on("--charts") { opts[:charts] = true }
  o.on("--out PATH") { |v| opts[:out] = v }
  o.on("--tasks LIST") { |v| opts[:tasks] = v.split(",") }
  o.on("--emery-labels LIST") { |v| opts[:emery_labels] = v.split(",") }
  o.on("--other-labels LIST") { |v| opts[:other_labels] = v.split(",") }
end.parse!

rows = File.readlines(LEDGER).map { |l| JSON.parse(l) }
rows.select! { |r| r["label"] == opts[:label] } if opts[:label]
if opts[:emery_labels] || opts[:other_labels]
  rows.select! do |r|
    if r["arm"] == "emery-skill"
      opts[:emery_labels].nil? || opts[:emery_labels].include?(r["label"])
    else
      opts[:other_labels].nil? || opts[:other_labels].include?(r["label"])
    end
  end
end
rows.select! { |r| opts[:tasks].include?(r["task"]) } if opts[:tasks]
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
  w = 1000
  h = 460
  pad_l = 74
  pad_r = 32
  pad_t = 82
  pad_b = 96
  plot_w = w - pad_l - pad_r
  plot_h = h - pad_t - pad_b

  short_names = {
    "emery-skill" => "Emery",
    "rust" => "Rust",
    "go" => "Go",
    "blood" => "Blood",
    "typescript" => "TS",
    "ruby" => "Ruby",
    "python" => "Python"
  }

  all_vals = values_map.values.compact
  max_v = (all_vals.max || 1.0) * 1.18
  max_v = 1.0 if max_v <= 0

  group_gap = 28.0
  group_w = (plot_w - group_gap * (tasks.size - 1)) / tasks.size
  bar_gap = 6.0
  bar_w = (group_w - bar_gap * (arms.size - 1)) / arms.size

  svg = []
  svg << %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{w} #{h}" width="#{w}" height="#{h}" style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; background: #ffffff;">)
  svg << %(<rect width="#{w}" height="#{h}" fill="#ffffff" rx="8"/>)
  svg << %(<text x="#{pad_l}" y="32" font-size="20" font-weight="700" fill="#0f172a">#{xml_esc(title)}</text>)
  svg << %(<text x="#{pad_l}" y="52" font-size="13" fill="#475569">#{xml_esc(subtitle)}</text>)

  # Plot backdrop
  svg << %(<rect x="#{pad_l}" y="#{pad_t}" width="#{plot_w}" height="#{plot_h}" fill="#f8fafc" stroke="#cbd5e1" stroke-width="1"/>)

  # Grid lines
  5.times do |i|
    frac = i / 4.0
    y = pad_t + plot_h * (1.0 - frac)
    val = max_v * frac
    svg << %(<line x1="#{pad_l}" y1="#{y.round(1)}" x2="#{pad_l + plot_w}" y2="#{y.round(1)}" stroke="#e2e8f0" stroke-width="1"/>)
    lbl = dec.zero? ? val.round.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse : format("%.#{dec}f", val)
    svg << %(<text x="#{pad_l - 10}" y="#{(y + 4).round(1)}" text-anchor="end" font-size="11" fill="#64748b">#{xml_esc(lbl)}#{xml_esc(unit)}</text>)
  end

  tasks.each_with_index do |task, ti|
    gx = pad_l + ti * (group_w + group_gap)

    # Subtle separator between task groups
    if ti > 0
      sx = gx - group_gap / 2.0
      svg << %(<line x1="#{sx.round(1)}" y1="#{pad_t}" x2="#{sx.round(1)}" y2="#{pad_t + plot_h}" stroke="#cbd5e1" stroke-width="1" stroke-dasharray="4,4"/>)
    end

    arms.each_with_index do |arm, ai|
      v = values_map[[task, arm]] || 0.0
      bh = (v / max_v) * plot_h
      bx = gx + ai * (bar_w + bar_gap)
      by = pad_t + plot_h - bh
      cx = bx + bar_w / 2.0

      svg << %(<rect x="#{bx.round(1)}" y="#{by.round(1)}" width="#{bar_w.round(1)}" height="#{bh.round(1)}" rx="3" fill="#{ARM_COLORS[arm] || '#64748b'}"/>)

      # Value label above bar (compact format so adjacent numbers never collide)
      lbl = if !dec.zero?
              format("%.1f", v)
            elsif v >= 1000
              format("%.1fk", v / 1000.0)
            else
              v.round.to_s
            end
      svg << %(<text x="#{cx.round(1)}" y="#{(by - 6).round(1)}" text-anchor="middle" font-size="10.5" font-weight="700" fill="#0f172a">#{xml_esc(lbl)}</text>)

      # Language name directly beneath every bar (angled cleanly at -38 deg)
      sname = short_names[arm] || ARM_LABELS[arm] || arm
      ly = pad_t + plot_h + 14
      weight = arm == "emery-skill" ? "700" : "500"
      lcol = arm == "emery-skill" ? "#be123c" : "#334155"
      svg << %(<text x="#{cx.round(1)}" y="#{ly}" text-anchor="end" font-size="11" font-weight="#{weight}" fill="#{lcol}" transform="rotate(-38 #{cx.round(1)} #{ly})">#{xml_esc(sname)}</text>)
    end

    # Task group title at bottom center
    tcx = gx + group_w / 2.0
    svg << %(<text x="#{tcx.round(1)}" y="#{h - 14}" text-anchor="middle" font-size="14" font-weight="700" fill="#0f172a">#{xml_esc(task)}</text>)
  end

  svg << %(</svg>)
  FileUtils.mkdir_p(File.dirname(path))
  File.write(path, svg.join("\n") + "\n")
end

def pareto_frontier_min(points)
  # Lower raw x and lower raw y are both better (plotted up and to the right via inverted axes).
  non_dom = points.select do |p|
    points.none? { |q| q != p && q[:x] <= p[:x] && q[:y] <= p[:y] && (q[:x] < p[:x] || q[:y] < p[:y]) }
  end
  # Sort left-to-right on screen (descending raw x when x is inverted)
  non_dom.sort_by { |p| [-p[:x], p[:y]] }
end

def xml_esc(str)
  str.to_s.gsub("&", "&amp;").gsub("<", "&lt;").gsub(">", "&gt;")
end

def fmt_axis_val(val, unit)
  case unit
  when "k" then "#{(val / 1000.0).round}k"
  when "ms" then val >= 10 ? "#{val.round} ms" : "#{format('%.1f', val)} ms"
  when "MB" then "#{val.round} MB"
  when "s" then "#{val.round}s"
  else val.round.to_s.reverse.gsub(/(\d{3})(?=\d)/, '\\1,').reverse
  end
end

def boxes_overlap?(a, b, pad: 4)
  !(a[2] + pad < b[0] || b[2] + pad < a[0] || a[3] + pad < b[1] || b[3] + pad < a[1])
end

def write_pareto_svg(path, title, subtitle, x_label, y_label, points, quadrants:, x_log: false, x_unit: "", y_unit: "", native_zoom: false, label_overrides: {})
  w = 960
  h = 520
  pad_l = 92
  pad_r = 46
  pad_t = 76
  pad_b = 72
  plot_w = w - pad_l - pad_r
  plot_h = h - pad_t - pad_b

  xs = points.map { |p| p[:x] }
  ys = points.map { |p| p[:y] }

  if x_log
    min_x = [xs.min * 0.68, 1.0].max
    max_x = xs.max * 1.45
    tx = ->(v) { pad_l + ((Math.log10(max_x) - Math.log10(v)) / (Math.log10(max_x) - Math.log10(min_x))) * plot_w }
    mid_x_val = Math.sqrt(min_x * max_x)
    x_ticks = [2.0, 5.0, 10.0, 20.0, 50.0, 100.0, 200.0].select { |v| v >= min_x && v <= max_x }
  else
    min_x = [xs.min * 0.78, 0.0].max
    max_x = xs.max * 1.18
    tx = ->(v) { pad_l + ((max_x - v) / (max_x - min_x)) * plot_w }
    mid_x_val = (min_x + max_x) / 2.0
    x_ticks = 5.times.map { |i| max_x - (max_x - min_x) * i / 4.0 }
  end

  min_y = [ys.min * 0.74, 0.0].max
  max_y = ys.max * 1.18
  ty = ->(v) { pad_t + ((v - min_y) / (max_y - min_y)) * plot_h }
  mid_y_val = (min_y + max_y) / 2.0

  qx = tx.call(mid_x_val)
  qy = ty.call(mid_y_val)

  frontier = pareto_frontier_min(points)
  frontier_arms = frontier.map { |p| p[:arm] }

  svg = []
  svg << %(<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 #{w} #{h}" width="#{w}" height="#{h}" style="font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif; background: #ffffff;">)
  svg << %(<rect width="#{w}" height="#{h}" fill="#ffffff" rx="8"/>)
  svg << %(<text x="#{pad_l}" y="32" font-size="20" font-weight="700" fill="#0f172a">#{xml_esc(title)}</text>)
  svg << %(<text x="#{pad_l}" y="52" font-size="13" fill="#475569">#{xml_esc(subtitle)}</text>)

  # Plot area & subtle green tint on Top-Right Sweet Spot quadrant
  svg << %(<rect x="#{pad_l}" y="#{pad_t}" width="#{plot_w}" height="#{plot_h}" fill="#f8fafc" stroke="#cbd5e1" stroke-width="1"/>)
  svg << %(<rect x="#{qx.round(1)}" y="#{pad_t}" width="#{(pad_l + plot_w - qx).round(1)}" height="#{(qy - pad_t).round(1)}" fill="#ecfdf5" fill-opacity="0.75"/>)

  # Grid lines (Y)
  5.times do |i|
    frac = i / 4.0
    val = min_y + (max_y - min_y) * frac
    y = ty.call(val)
    svg << %(<line x1="#{pad_l}" y1="#{y.round(1)}" x2="#{pad_l + plot_w}" y2="#{y.round(1)}" stroke="#e2e8f0" stroke-width="1"/>)
    svg << %(<text x="#{pad_l - 10}" y="#{(y + 4).round(1)}" text-anchor="end" font-size="11" fill="#64748b">#{xml_esc(fmt_axis_val(val, y_unit))}</text>)
  end

  # Grid lines (X)
  x_ticks.each do |val|
    x = tx.call(val)
    svg << %(<line x1="#{x.round(1)}" y1="#{pad_t}" x2="#{x.round(1)}" y2="#{pad_t + plot_h}" stroke="#e2e8f0" stroke-width="1"/>)
    svg << %(<text x="#{x.round(1)}" y="#{pad_t + plot_h + 20}" text-anchor="middle" font-size="11" fill="#64748b">#{xml_esc(fmt_axis_val(val, x_unit))}</text>)
  end

  # Quadrant divider crosshairs (dashed)
  svg << %(<line x1="#{qx.round(1)}" y1="#{pad_t}" x2="#{qx.round(1)}" y2="#{pad_t + plot_h}" stroke="#94a3b8" stroke-width="1.2" stroke-dasharray="4,4"/>)
  svg << %(<line x1="#{pad_l}" y1="#{qy.round(1)}" x2="#{pad_l + plot_w}" y2="#{qy.round(1)}" stroke="#94a3b8" stroke-width="1.2" stroke-dasharray="4,4"/>)

  # Quadrant corner labels
  svg << %(<text x="#{pad_l + 12}" y="#{pad_t + 20}" font-size="11" font-weight="600" fill="#64748b">#{xml_esc(quadrants[:tl])}</text>)
  if native_zoom
    svg << %(<text x="#{(qx + 12).round(1)}" y="#{pad_t + 20}" text-anchor="start" font-size="12" font-weight="700" fill="#047857">#{xml_esc(quadrants[:tr])} ↗</text>)
  else
    svg << %(<text x="#{pad_l + plot_w - 12}" y="#{pad_t + 20}" text-anchor="end" font-size="12" font-weight="700" fill="#047857">#{xml_esc(quadrants[:tr])} ↗</text>)
  end
  svg << %(<text x="#{pad_l + 12}" y="#{pad_t + plot_h - 10}" font-size="11" font-weight="600" fill="#94a3b8">#{xml_esc(quadrants[:bl])}</text>)
  svg << %(<text x="#{pad_l + plot_w - 12}" y="#{pad_t + plot_h - 10}" text-anchor="end" font-size="11" font-weight="600" fill="#64748b">#{xml_esc(quadrants[:br])}</text>)

  # Axis titles
  svg << %(<text x="#{(pad_l + plot_w / 2.0).round(1)}" y="#{h - 18}" text-anchor="middle" font-size="13" font-weight="600" fill="#1e293b">#{xml_esc(x_label)}</text>)
  svg << %(<text x="22" y="#{(pad_t + plot_h / 2.0).round(1)}" text-anchor="middle" font-size="13" font-weight="600" fill="#1e293b" transform="rotate(-90 22 #{(pad_t + plot_h / 2.0).round(1)})">#{xml_esc(y_label)}</text>)

  # Solid Pareto frontier polyline
  frontier_segments = []
  if frontier.size >= 2
    f_coords = frontier.map { |p| [tx.call(p[:x]), ty.call(p[:y])] }
    f_coords.each_cons(2) { |a, b| frontier_segments << [a[0], a[1], b[0], b[1]] }
    line_pts = f_coords.map { |x, y| "#{x.round(1)},#{y.round(1)}" }.join(" ")
    svg << %(<polyline points="#{line_pts}" fill="none" stroke="#0f172a" stroke-width="2.2"/>)
  end

  # Helper: does a label box come close to any Pareto frontier line segment?
  hits_frontier = lambda do |box|
    bx0, by0, bx1, by1 = box[0] - 4, box[1] - 4, box[2] + 4, box[3] + 4
    frontier_segments.any? do |x1, y1, x2, y2|
      (0..14).any? do |k|
        t = k / 14.0
        px = x1 + (x2 - x1) * t
        py = y1 + (y2 - y1) * t
        px >= bx0 && px <= bx1 && py >= by0 && py <= by1
      end
    end
  end

  # Reserve obstacle boxes: quadrant corner labels + all plotted dots
  placed_boxes = [
    [pad_l + 6, pad_t + 4, pad_l + 190, pad_t + 28],
    native_zoom ? [qx + 8, pad_t + 4, qx + 250, pad_t + 28] : [pad_l + plot_w - 230, pad_t + 4, pad_l + plot_w - 4, pad_t + 28],
    [pad_l + 6, pad_t + plot_h - 28, pad_l + 190, pad_t + plot_h - 4],
    [pad_l + plot_w - 210, pad_t + plot_h - 28, pad_l + plot_w - 4, pad_t + plot_h - 4]
  ]

  # Optional inset zoom-in box for native memory cluster (bottom-right empty area)
  native_arms = %w[emery-skill rust go blood]
  if native_zoom
    ix, iy, iw, ih = pad_l + plot_w - 370, pad_t + plot_h - 210, 350, 172
    placed_boxes << [ix - 8, iy - 8, ix + iw + 8, iy + ih + 8]
  end

  dot_coords = points.map do |p|
    cx = tx.call(p[:x])
    cy = ty.call(p[:y])
    placed_boxes << [cx - 13, cy - 13, cx + 13, cy + 13]
    [p, cx, cy]
  end

  # Draw dots
  dot_coords.each do |p, cx, cy|
    col = ARM_COLORS[p[:arm]] || "#64748b"
    on_f = frontier_arms.include?(p[:arm])
    svg << %(<circle cx="#{cx.round(1)}" cy="#{cy.round(1)}" r="#{on_f ? 8.5 : 6.5}" fill="#{col}" stroke="#ffffff" stroke-width="2.5"/>)
    if on_f
      svg << %(<circle cx="#{cx.round(1)}" cy="#{cy.round(1)}" r="11.5" fill="none" stroke="#{col}" stroke-width="1.5" stroke-opacity="0.45"/>)
    end
  end

  # Helper: do two 2D segments intersect? (prevents crossed leader lines)
  segs_cross = lambda do |a, b|
    ccw = ->(px, py, qx, qy, rx, ry) { (ry - py) * (qx - px) > (qy - py) * (rx - px) }
    ax1, ay1, ax2, ay2 = a
    bx1, by1, bx2, by2 = b
    ccw.call(ax1, ay1, bx1, by1, bx2, by2) != ccw.call(ax2, ay2, bx1, by1, bx2, by2) &&
      ccw.call(ax1, ay1, ax2, ay2, bx1, by1) != ccw.call(ax1, ay1, ax2, ay2, bx2, by2)
  end
  placed_leaders = []

  # Collision-free label placement (top-to-bottom so higher dots claim upper labels and lower dots claim lower labels)
  dot_coords.sort_by { |_, _, cy| cy }.each do |p, cx, cy|
    next if native_zoom && native_arms.include?(p[:arm])

    name = ARM_LABELS[p[:arm]]
    detail = p[:detail]
    bw = [name.length * 8.2, detail.length * 6.5].max + 10
    bh = 30.0

    # Candidate offsets: [dx, dy, anchor]
    candidates = [
      [16, -10, "start"], [-16, -10, "end"],
      [20, -28, "start"], [-20, -28, "end"],
      [16, 22, "start"], [-16, 22, "end"],
      [0, -30, "middle"], [0, 32, "middle"],
      [24, -40, "start"], [-24, -40, "end"],
      [24, 38, "start"], [-24, 38, "end"],
      [-36, -12, "end"], [36, -12, "start"],
      [-36, 24, "end"], [36, 24, "start"],
      [-28, -54, "end"], [28, -54, "start"],
      [-28, 54, "end"], [28, 54, "start"],
      [-64, -28, "end"], [64, -28, "start"],
      [-64, 34, "end"], [64, 34, "start"],
      [-86, -46, "end"], [-86, 48, "end"],
      [86, -46, "start"], [86, 48, "start"]
    ]

    # Prefer explicit per-chart override when provided, else collision-free candidate search
    chosen = nil
    if (ov = label_overrides[p[:arm]])
      dx, dy, anchor = ov
      lx = cx + dx
      ly = cy + dy
      x0 = anchor == "start" ? lx : (anchor == "end" ? lx - bw : lx - bw / 2.0)
      chosen = [lx, ly, anchor, [x0, ly - 13, x0 + bw, ly + 17]]
    end

    [true, false].each do |strict|
      break if chosen
      candidates.each do |dx, dy, anchor|
        lx = cx + dx
        ly = cy + dy
        x0 = case anchor
             when "start" then lx
             when "end" then lx - bw
             else lx - bw / 2.0
             end
        box = [x0, ly - 13, x0 + bw, ly + 17]
        next if box[0] < pad_l + 4 || box[2] > pad_l + plot_w - 4 || box[1] < pad_t + 4 || box[3] > pad_t + plot_h - 4
        next if placed_boxes.any? { |ob| boxes_overlap?(box, ob, pad: 5) }
        tx_e = anchor == "start" ? box[0] - 3 : (anchor == "end" ? box[2] + 3 : (box[0] + box[2]) / 2.0)
        ty_e = anchor == "middle" ? ((box[1] > cy) ? box[1] - 2 : box[3] + 2) : (box[1] + box[3]) / 2.0
        seg = [cx, cy, tx_e, ty_e]
        next if strict && (hits_frontier.call(box) || placed_leaders.any? { |l| segs_cross.call(seg, l) })

        chosen = [lx, ly, anchor, box]
        break
      end
    end

    # Fallback if crowded: pick candidate with minimum overlap
    unless chosen
      best = candidates.min_by do |dx, dy, anchor|
        lx = cx + dx
        ly = cy + dy
        x0 = anchor == "start" ? lx : (anchor == "end" ? lx - bw : lx - bw / 2.0)
        box = [x0, ly - 13, x0 + bw, ly + 17]
        oob = (box[0] < pad_l ? 100 : 0) + (box[2] > pad_l + plot_w ? 100 : 0) + (box[1] < pad_t ? 100 : 0) + (box[3] > pad_t + plot_h ? 100 : 0)
        oob + placed_boxes.count { |ob| boxes_overlap?(box, ob, pad: 2) } * 10 + (hits_frontier.call(box) ? 3 : 0)
      end
      dx, dy, anchor = best
      lx = (cx + dx).clamp(pad_l + 8, pad_l + plot_w - 8)
      ly = (cy + dy).clamp(pad_t + 20, pad_t + plot_h - 20)
      x0 = anchor == "start" ? lx : (anchor == "end" ? lx - bw : lx - bw / 2.0)
      chosen = [lx, ly, anchor, [x0, ly - 13, x0 + bw, ly + 17]]
    end

    lx, ly, anchor, box = chosen
    placed_boxes << box

    # Draw subtle leader line from circle edge to box edge if label moved away from dot
    tx_end = anchor == "start" ? box[0] - 3 : (anchor == "end" ? box[2] + 3 : (box[0] + box[2]) / 2.0)
    ty_end = if anchor == "middle"
               (box[1] > cy) ? box[1] - 2 : box[3] + 2
             else
               (box[1] + box[3]) / 2.0
             end
    dist = Math.hypot(tx_end - cx, ty_end - cy)
    if dist > 22
      r_start = frontier_arms.include?(p[:arm]) ? 12.0 : 8.0
      sx = cx + (tx_end - cx) * (r_start / dist)
      sy = cy + (ty_end - cy) * (r_start / dist)
      placed_leaders << [cx, cy, tx_end, ty_end]
      svg << %(<line x1="#{sx.round(1)}" y1="#{sy.round(1)}" x2="#{tx_end.round(1)}" y2="#{ty_end.round(1)}" stroke="#94a3b8" stroke-width="1"/>)
    end

    col = p[:arm] == "emery-skill" ? "#be123c" : "#0f172a"
    svg << %(<text x="#{lx.round(1)}" y="#{ly.round(1)}" text-anchor="#{anchor}" font-size="13" font-weight="700" fill="#{col}">#{xml_esc(name)}</text>)
    svg << %(<text x="#{lx.round(1)}" y="#{(ly + 14).round(1)}" text-anchor="#{anchor}" font-size="11" fill="#475569">#{xml_esc(detail)}</text>)
  end

  # Render inset zoom box for the native cluster on Peak Memory vs Runtime Speed
  if native_zoom
    npts = points.select { |p| native_arms.include?(p[:arm]) }
    if npts.any?
      # Dashed highlight box around the native cluster in main plot
      ncx = npts.map { |p| tx.call(p[:x]) }
      ncy = npts.map { |p| ty.call(p[:y]) }
      bx0, by0 = ncx.min - 16, ncy.min - 16
      bx1, by1 = ncx.max + 16, ncy.max + 16
      svg << %(<rect x="#{bx0.round(1)}" y="#{by0.round(1)}" width="#{(bx1 - bx0).round(1)}" height="#{(by1 - by0).round(1)}" fill="none" stroke="#475569" stroke-width="1.2" stroke-dasharray="3,3" rx="4"/>)

      ix, iy, iw, ih = pad_l + plot_w - 370, pad_t + plot_h - 210, 350, 172
      svg << %(<line x1="#{bx0.round(1)}" y1="#{by1.round(1)}" x2="#{ix}" y2="#{iy}" stroke="#94a3b8" stroke-width="1" stroke-dasharray="3,3"/>)
      svg << %(<line x1="#{bx1.round(1)}" y1="#{by1.round(1)}" x2="#{ix + iw}" y2="#{iy}" stroke="#94a3b8" stroke-width="1" stroke-dasharray="3,3"/>)

      svg << %(<rect x="#{ix}" y="#{iy}" width="#{iw}" height="#{ih}" fill="#ffffff" stroke="#64748b" stroke-width="1.2" rx="6"/>)
      svg << %(<text x="#{ix + 12}" y="#{iy + 20}" font-size="11.5" font-weight="700" fill="#0f172a">Zoom: Native Cluster (12.0 to 12.1 MB RSS)</text>)

      # Horizontal layout inside inset ordered by speed (slower left -> faster right)
      sorted_n = npts.sort_by { |p| -p[:x] }
      z_min_x = sorted_n.map { |p| p[:x] }.min * 0.92
      z_max_x = sorted_n.map { |p| p[:x] }.max * 1.08
      z_tx = ->(v) { ix + 34 + ((z_max_x - v) / [z_max_x - z_min_x, 0.01].max) * (iw - 102) }
      base_y = iy + 96
      svg << %(<line x1="#{ix + 18}" y1="#{base_y}" x2="#{ix + iw - 18}" y2="#{base_y}" stroke="#e2e8f0" stroke-width="1.5"/>)
      svg << %(<text x="#{ix + iw - 16}" y="#{iy + ih - 10}" text-anchor="end" font-size="10" fill="#64748b">faster →</text>)

      # Clean non-overlapping label placement for the 4 native dots:
      # idx 0 (Go): centered above; idx 1 (Emery): below-left; idx 2 (Rust): centered above; idx 3 (Blood): below-right
      sorted_n.each_with_index do |p, idx|
        zx = z_tx.call(p[:x])
        col = ARM_COLORS[p[:arm]] || "#64748b"
        svg << %(<circle cx="#{zx.round(1)}" cy="#{base_y}" r="7" fill="#{col}" stroke="#ffffff" stroke-width="2"/>)
        lcol = p[:arm] == "emery-skill" ? "#be123c" : "#0f172a"
        case idx
        when 0, 2
          ly = base_y - 30
          svg << %(<line x1="#{zx.round(1)}" y1="#{base_y - 7}" x2="#{zx.round(1)}" y2="#{ly + 15}" stroke="#cbd5e1" stroke-width="1"/>)
          svg << %(<text x="#{zx.round(1)}" y="#{ly}" text-anchor="middle" font-size="11.5" font-weight="700" fill="#{lcol}">#{xml_esc(ARM_LABELS[p[:arm]])}</text>)
          svg << %(<text x="#{zx.round(1)}" y="#{ly + 13}" text-anchor="middle" font-size="10" fill="#475569">#{format('%.1f', p[:x])} ms</text>)
        when 1
          lx = zx - 16
          ly = base_y + 28
          svg << %(<line x1="#{(zx - 4).round(1)}" y1="#{base_y + 6}" x2="#{(lx + 4).round(1)}" y2="#{ly - 10}" stroke="#cbd5e1" stroke-width="1"/>)
          svg << %(<text x="#{lx.round(1)}" y="#{ly}" text-anchor="end" font-size="11.5" font-weight="700" fill="#{lcol}">#{xml_esc(ARM_LABELS[p[:arm]])}</text>)
          svg << %(<text x="#{lx.round(1)}" y="#{ly + 13}" text-anchor="end" font-size="10" fill="#475569">#{format('%.1f', p[:x])} ms</text>)
        else
          lx = zx + 16
          ly = base_y + 28
          svg << %(<line x1="#{(zx + 4).round(1)}" y1="#{base_y + 6}" x2="#{(lx - 4).round(1)}" y2="#{ly - 10}" stroke="#cbd5e1" stroke-width="1"/>)
          svg << %(<text x="#{lx.round(1)}" y="#{ly}" text-anchor="start" font-size="11.5" font-weight="700" fill="#{lcol}">#{xml_esc(ARM_LABELS[p[:arm]])}</text>)
          svg << %(<text x="#{lx.round(1)}" y="#{ly + 13}" text-anchor="start" font-size="10" fill="#475569">#{format('%.1f', p[:x])} ms</text>)
        end
      end
    end
  end

  svg << %(</svg>)
  FileUtils.mkdir_p(File.dirname(path))
  File.write(path, svg.join("\n") + "\n")
end

if opts[:charts]
  # Geometric-mean runtime in real milliseconds across complete tasks, plus min..max across blocks
  complete_tasks = tasks.select { |t| arms.all? { |a| (task_stats.dig([t, a], :ms) || 0) > 0 } }
  geomean_ms = {}
  geomean_ms_range = {}
  arms.each do |arm|
    vals = complete_tasks.map { |t| task_stats.dig([t, arm], :ms) }.compact.select { |v| v > 0 }
    next if vals.empty?
    geomean_ms[arm] = Math.exp(vals.map { |v| Math.log(v) }.sum / vals.size)
    # Per-task best and worst run geometric means (shows full observed speed envelope without cherry-picking)
    mins = complete_tasks.map { |t| run_totals.select { |r| r[:task] == t && r[:arm] == arm && r[:p2_pass] }.map { |r| r[:run_ms] }.compact.min }.compact
    maxs = complete_tasks.map { |t| run_totals.select { |r| r[:task] == t && r[:arm] == arm && r[:p2_pass] }.map { |r| r[:run_ms] }.compact.max }.compact
    if mins.size == complete_tasks.size && maxs.size == complete_tasks.size
      geomean_ms_range[arm] = [
        Math.exp(mins.map { |v| Math.log(v) }.sum / mins.size),
        Math.exp(maxs.map { |v| Math.log(v) }.sum / maxs.size)
      ]
    end
  end

  arm_range = ->(arm, field) {
    vs = run_totals.select { |r| r[:arm] == arm && r[:p2_pass] }.map { |r| r[field] }.compact.sort
    return [nil, nil] if vs.size < 2
    [vs[vs.size / 4], vs[(vs.size * 3) / 4]] # IQR (25th..75th percentile)
  }

  pareto_code_pts = arms.map do |arm|
    next unless geomean_ms[arm] && overall_stats.dig(arm, :sloc)
    sloc = overall_stats[arm][:sloc]
    xm, xM = geomean_ms_range[arm] || [nil, nil]
    ym, yM = arm_range.call(arm, :final_sloc)
    { arm: arm, x: geomean_ms[arm], y: sloc.to_f, x_min: xm, x_max: xM, y_min: ym, y_max: yM, detail: "#{format('%.1f', geomean_ms[arm])} ms, #{sloc.round} SLOC" }
  end.compact

  pareto_tok_pts = arms.map do |arm|
    next unless geomean_ms[arm] && overall_stats.dig(arm, :out)
    out_t = overall_stats[arm][:out]
    xm, xM = geomean_ms_range[arm] || [nil, nil]
    ym, yM = arm_range.call(arm, :total_out)
    { arm: arm, x: geomean_ms[arm], y: out_t.to_f, x_min: xm, x_max: xM, y_min: ym, y_max: yM, detail: "#{format('%.1f', geomean_ms[arm])} ms, #{fmt(out_t)} tok" }
  end.compact

  pareto_ergo_pts = arms.map do |arm|
    next unless overall_stats.dig(arm, :sloc) && overall_stats.dig(arm, :out)
    sloc = overall_stats[arm][:sloc]
    out_t = overall_stats[arm][:out]
    xm, xM = arm_range.call(arm, :final_sloc)
    ym, yM = arm_range.call(arm, :total_out)
    { arm: arm, x: sloc.to_f, y: out_t.to_f, x_min: xm, x_max: xM, y_min: ym, y_max: yM, detail: "#{sloc.round} SLOC, #{fmt(out_t)} tok" }
  end.compact

  pareto_prod_pts = arms.map do |arm|
    next unless geomean_ms[arm] && overall_stats.dig(arm, :rss)
    rss = overall_stats[arm][:rss]
    xm, xM = geomean_ms_range[arm] || [nil, nil]
    ym, yM = arm_range.call(arm, :rss_mb)
    { arm: arm, x: geomean_ms[arm], y: rss.to_f, x_min: xm, x_max: xM, y_min: ym, y_max: yM, detail: "#{format('%.1f', geomean_ms[arm])} ms, #{format('%.1f', rss)} MB" }
  end.compact

  pareto_novelty_pts = arms.map do |arm|
    next unless overall_stats.dig(arm, :sec) && overall_stats.dig(arm, :inp)
    sec = overall_stats[arm][:sec]
    inp = overall_stats[arm][:inp]
    xm, xM = arm_range.call(arm, :total_sec)
    ym, yM = arm_range.call(arm, :total_in)
    { arm: arm, x: sec.to_f, y: inp.to_f, x_min: xm, x_max: xM, y_min: ym, y_max: yM, detail: "#{sec.round}s, #{(inp / 1000.0).round}k in tok" }
  end.compact

  write_pareto_svg(
    File.join(CHARTS_DIR, "pareto_code_vs_speed.svg"),
    "Lines of Code vs. Runtime Speed",
    "Geometric-mean runtime across tasks (ms, log scale) vs. median final lines of code (#{rows.size} sessions)",
    "Runtime (ms, faster →)",
    "Lines of Code (SLOC, fewer ↑)",
    pareto_code_pts,
    quadrants: { tl: "Concise, Slower", tr: "Fast & Concise (Sweet Spot)", bl: "Slower & Larger", br: "Fast, More Code" },
    x_log: true, x_unit: "ms", y_unit: ""
  )

  write_pareto_svg(
    File.join(CHARTS_DIR, "pareto_tokens_vs_speed.svg"),
    "Agent Output Tokens vs. Runtime Speed",
    "Geometric-mean runtime across tasks (ms, log scale) vs. median Phase 1+2 output tokens (#{rows.size} sessions)",
    "Runtime (ms, faster →)",
    "Agent Output Tokens (fewer ↑)",
    pareto_tok_pts,
    quadrants: { tl: "Fewer Tokens, Slower", tr: "Fast & Token-Efficient", bl: "More Tokens & Slower", br: "Fast, More Tokens" },
    x_log: true, x_unit: "ms", y_unit: ""
  )

  write_pareto_svg(
    File.join(CHARTS_DIR, "pareto_tokens_vs_code.svg"),
    "Agent Output Tokens vs. Lines of Code",
    "Median final lines of code (SLOC) vs. median Phase 1+2 agent output tokens (#{rows.size} sessions)",
    "Lines of Code (SLOC, fewer →)",
    "Agent Output Tokens (fewer ↑)",
    pareto_ergo_pts,
    quadrants: { tl: "Fewer Tokens, More Code", tr: "Small Code & Few Tokens", bl: "More Code & More Tokens", br: "Small Code, More Tokens" },
    x_log: false, x_unit: "", y_unit: "",
    label_overrides: { "python" => [16, 4, "start"], "emery-skill" => [0, 32, "middle"] }
  )

  write_pareto_svg(
    File.join(CHARTS_DIR, "pareto_speed_vs_memory.svg"),
    "Peak Memory vs. Runtime Speed",
    "Geometric-mean runtime across tasks (ms, log scale) vs. median peak RSS memory (#{rows.size} sessions)",
    "Runtime (ms, faster →)",
    "Peak Memory (MB, less ↑)",
    pareto_prod_pts,
    quadrants: { tl: "Low Memory, Slower", tr: "Fast & Lean (Zero-Cost Native)", bl: "Slower & High Memory", br: "Fast, High Memory" },
    x_log: true, x_unit: "ms", y_unit: "MB", native_zoom: true
  )

  write_pareto_svg(
    File.join(CHARTS_DIR, "pareto_novelty_tax.svg"),
    "Agent Active Time vs. Total Input Tokens",
    "Median Phase 1+2 agent active time (seconds) vs. total input tokens (#{rows.size} sessions)",
    "Agent Active Time (seconds, faster →)",
    "Total Input Tokens (fewer ↑)",
    pareto_novelty_pts,
    quadrants: { tl: "Fewer Input Tokens, Slower", tr: "Fast & Low Context Overhead", bl: "Slower & High Context Overhead", br: "Fast, High Context Overhead" },
    x_log: false, x_unit: "s", y_unit: "k",
    label_overrides: { "typescript" => [-16, -12, "end"], "rust" => [16, 22, "start"], "python" => [0, -28, "middle"] }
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
