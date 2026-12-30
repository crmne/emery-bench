#!/usr/bin/env ruby
# frozen_string_literal: true

# Quiet sequential runtime & peak RSS benchmark pass over all passing workspaces
# for a given label in results/runs.jsonl. Avoids CPU contention from parallel runs.
#
# Usage:
#   ruby bin/measure_perf.rb --label LABEL [--emery PATH]

require "json"
require "open3"
require "optparse"
require "shellwords"
require "yaml"

ROOT = File.expand_path("..", __dir__)
ARMS_CFG = YAML.load_file(File.join(ROOT, "arms.yml"))
LEDGER = File.join(ROOT, "results", "runs.jsonl")
RUNS_DIR = File.join(ROOT, "runs")
CACHE_DIR = File.join(ROOT, ".cache", "toolchains")

opts = { label: nil, emery: nil }
OptionParser.new do |o|
  o.on("--label NAME") { |v| opts[:label] = v }
  o.on("--emery PATH") { |v| opts[:emery] = v }
end.parse!

abort "No ledger at #{LEDGER}" unless File.exist?(LEDGER)

tools = {
  emery: opts[:emery] || File.join(CACHE_DIR, "emery", "emery"),
  blood: File.join(CACHE_DIR, "blood", "bin", "blood"),
  rattle: ENV["RATTLE_BIN"] || File.join(CACHE_DIR, "rattle", "build", "rattle")
}

rows = File.readlines(LEDGER).map { |l| JSON.parse(l) }
updated = 0

rows.each do |r|
  next if opts[:label] && r["label"] != opts[:label]
  next unless r["phase"] == "phase2" && r["build_ok"]

  ws = File.join(RUNS_DIR, r["run_id"], "workspace")
  next unless Dir.exist?(ws)

  arm_cfg = ARMS_CFG[r["arm"]]
  run_cmd = Shellwords.split(format(arm_cfg["run_cmd"], **tools))
  oracle = File.join(ROOT, "tasks", r["task"], "oracle.rb")

  out, _, st = Open3.capture3("ruby", oracle, "phase2", r["eval_seed"].to_s, "--", *run_cmd, chdir: ws)
  parsed = JSON.parse(out) rescue nil
  next unless parsed

  r["passed"] = (st.success? && parsed["ok"] == true)
  r["oracle"] = parsed
  if parsed["perf"]
    r["perf"] = parsed["perf"]
    updated += 1
    puts "  #{r['label']} #{r['task']}/#{r['arm']}/b#{r['block']}: PASS #{parsed['perf']['median_ms']} ms, #{(parsed['perf']['peak_rss_kb'] / 1024.0).round(1)} MB"
  else
    puts "  #{r['label']} #{r['task']}/#{r['arm']}/b#{r['block']}: FAIL"
  end
end

File.write(LEDGER, rows.map { |r| JSON.generate(r) }.join("\n") + "\n")
puts "Updated quiet sequential perf for #{updated} passing phase2 runs."
