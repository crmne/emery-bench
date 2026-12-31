#!/usr/bin/env ruby
# frozen_string_literal: true

# Reproducible multi-language coding-agent benchmark runner (emery-bench).
# Supports: rust, emery, emery-skill, ruby, blood, rattle.
# Drivers:  codex (Codex exec headless), claude (Claude Code headless).
#
# Usage:
#   ruby bin/run_bench.rb \
#     --arms rust,emery-skill,ruby,blood \
#     --tasks logstats,scheduler,expr \
#     --blocks 3 --phase2 --jobs 4 \
#     --driver codex --label v1-codex

require "digest"
require "fileutils"
require "json"
require "open3"
require "optparse"
require "securerandom"
require "shellwords"
require "time"
require "tmpdir"
require "yaml"
require_relative "draw"

ROOT = File.expand_path("..", __dir__)
ARMS_CFG = YAML.load_file(File.join(ROOT, "arms.yml"))
RESULTS_DIR = File.join(ROOT, "results")
LEDGER = File.join(RESULTS_DIR, "runs.jsonl")
RUNS_DIR = File.join(ROOT, "runs")
CACHE_DIR = File.join(ROOT, ".cache", "toolchains")

TOKEN_RE = /
  "(?:\\.|[^"\\\n])*" |
  '(?:\\.|[^'\\\n])*' |
  [A-Za-z_][A-Za-z0-9_]*[?!]? |
  \d+(?:\.\d+)?(?:_[A-Za-z0-9]+)? |
  \.\.\.?|\.\.=|::|->|=>|<=|>=|==|!=|&&|\|\||\*\*=?|<<|>>|\+=|-=|\*=|\/=|%=|&=|\|=|\^= |
  [^\s]
/x

PRICES = {
  "claude-opus-4-6" => { input: 15.0, output: 75.0, cache_read: 1.5, cache_write: 18.75 },
  "claude-sonnet-4-6" => { input: 3.0, output: 15.0, cache_read: 0.3, cache_write: 3.75 },
  "claude-haiku-4-5" => { input: 1.0, output: 5.0, cache_read: 0.1, cache_write: 1.25 },
  "claude-opus-5-5" => { input: 4.0, output: 20.0, cache_read: 0.2, cache_write: 5.0 },
  "claude-sonnet-5-5" => { input: 2.0, output: 10.0, cache_read: 0.1, cache_write: 2.5 },
  "gpt-6-astra" => { input: 10.0, output: 50.0, cache_read: 1.0, cache_write: 12.5 },
  "gpt-6.1-terra" => { input: 1.0, output: 5.0, cache_read: 0.05, cache_write: 1.25 },
  "gpt-5.4" => { input: 2.5, output: 15.0, cache_read: 0.25, cache_write: 0.0 }
}.freeze

def tool_paths(emery_override)
  emery = emery_override ||
          ENV["EMERY_BIN"] ||
          [File.join(CACHE_DIR, "emery", "emery")].find { |p| File.executable?(p) } ||
          "emery"
  blood = ENV["BLOOD_BIN"] ||
          [File.join(CACHE_DIR, "blood", "bin", "blood")].find { |p| File.executable?(p) } ||
          "blood"
  rattle = ENV["RATTLE_BIN"] ||
           [File.join(CACHE_DIR, "rattle", "build", "rattle")].find { |p| File.executable?(p) } ||
           "rattle"
  { emery: emery, blood: blood, rattle: rattle }
end

def expand_cmd(template, tools)
  format(template, emery: tools[:emery], blood: tools[:blood], rattle: tools[:rattle])
end

def measure_owned_code(workspace, arm_cfg)
  files = []
  Array(arm_cfg["owned_globs"]).each do |glob|
    Dir.glob(File.join(workspace, glob)).each do |f|
      next unless File.file?(f)
      rel = f.sub("#{workspace}/", "")
      ignored = Array(arm_cfg["ignore_globs"]).any? { |ig| File.fnmatch?(ig, rel, File::FNM_PATHNAME) }
      next if ignored
      files << f
    end
  end
  files.uniq!

  bytes = 0
  sloc = 0
  lex_tokens = 0
  comment = %w[.ey .rb .py].include?(arm_cfg["extension"]) ? "#" : "//"

  files.each do |f|
    txt = File.read(f)
    bytes += txt.bytesize
    sloc += txt.lines.count { |l| s = l.strip; !s.empty? && !s.start_with?(comment) }
    lex_tokens += txt.scan(TOKEN_RE).size
  end

  { files: files.size, bytes: bytes, sloc: sloc, lex_tokens: lex_tokens }
end

def compute_notional_usd(model, usage)
  p = PRICES[model]
  return nil unless p
  ((usage[:input] * p[:input] +
    usage[:output] * p[:output] +
    usage[:cache_read] * p[:cache_read] +
    usage[:cache_write] * p[:cache_write]) / 1_000_000.0).round(6)
end

def parse_stream_usage(stream_path, driver)
  usage = { input: 0, output: 0, cache_read: 0, cache_write: 0, tool_calls: 0, compile_attempts: 0, compile_failures: 0, reported_usd: nil, model_seen: nil }
  return usage unless File.exist?(stream_path)

  File.foreach(stream_path) do |line|
    ev = JSON.parse(line) rescue next

    case driver
    when "claude"
      if ev["type"] == "system" && ev["subtype"] == "init"
        usage[:model_seen] ||= ev["model"]
      elsif ev["type"] == "assistant" && ev.dig("message", "content").is_a?(Array)
        usage[:model_seen] ||= ev.dig("message", "model")
        ev["message"]["content"].each do |blk|
          if blk["type"] == "tool_use"
            usage[:tool_calls] += 1
            cmd = blk.dig("input", "command").to_s
            usage[:compile_attempts] += 1 if cmd.match?(/\b(rustc|cargo|emery|blood|bazel|go\s+build|bun\s+build|ruby\s+-c|py_compile)\b/)
          end
        end
      elsif ev["type"] == "user" && ev.dig("message", "content").is_a?(Array)
        ev["message"]["content"].each do |blk|
          if blk["type"] == "tool_result" && blk["is_error"]
            txt = blk["content"].to_s
            usage[:compile_failures] += 1 if txt.match?(/error(\[E\d+\])?:|SyntaxError|rejected|cannot compile|failed/i)
          end
        end
      elsif ev["type"] == "result"
        u = ev["usage"] || {}
        usage[:input] = u["input_tokens"].to_i
        usage[:output] = u["output_tokens"].to_i
        usage[:cache_read] = u["cache_read_input_tokens"].to_i
        usage[:cache_write] = u["cache_creation_input_tokens"].to_i
        usage[:reported_usd] = ev["total_cost_usd"]
      end
    when "codex"
      if ev["type"] == "item.completed" && ev["item"].is_a?(Hash)
        item = ev["item"]
        if item["type"] == "command_execution"
          usage[:tool_calls] += 1
          cmd = item["command"].to_s
          if cmd.match?(/\b(rustc|cargo|emery|blood|bazel|go\s+build|bun\s+build|ruby\s+-c|py_compile)\b/)
            usage[:compile_attempts] += 1
            usage[:compile_failures] += 1 if item["exit_code"].to_i != 0
          end
        end
      elsif ev["type"] == "turn.completed" && ev["usage"].is_a?(Hash)
        u = ev["usage"]
        usage[:input] += u["input_tokens"].to_i
        usage[:cache_read] += u["cached_input_tokens"].to_i
        usage[:output] += u["output_tokens"].to_i
      end
    when "agy"
      if ev["event"] == "step_update" && ev["step_update"].is_a?(Hash)
        su = ev["step_update"]
        if su["state"] == "DONE" && su["step_type"] == "tool_call"
          usage[:tool_calls] += 1
          cmd = su.dig("tool_call", "arguments").to_s
          if cmd.match?(/\b(rustc|cargo|emery|blood|bazel|go\s+build|bun\s+build|ruby\s+-c|py_compile)\b/)
            usage[:compile_attempts] += 1
            out = su.dig("tool_call", "output").to_s
            usage[:compile_failures] += 1 if out.match?(/error(\[E\d+\])?:|SyntaxError|rejected|Command exited with code [1-9]/i)
          end
        end
      elsif ev["event"] == "result" && ev["result"].is_a?(Hash)
        u = ev["result"]["usage"] || {}
        usage[:input] = u["input_tokens"].to_i
        usage[:output] = u["output_tokens"].to_i
        usage[:cache_read] = u["cache_read_tokens"].to_i
      end
    end
  end
  usage
end

def run_agent(driver, model, workspace, prompt_text, stream_path, timeout_s, tools)
  extra_dirs = [File.dirname(tools[:emery]), File.dirname(tools[:blood]), File.dirname(tools[:rattle])].select { |d| d && d != "." && Dir.exist?(d) }.uniq
  env = { "PATH" => (extra_dirs + [ENV["PATH"]]).join(":") }

  cmd = case driver
        when "claude"
          base = ["claude", "-p", prompt_text, "--dangerously-skip-permissions", "--output-format", "stream-json", "--verbose"]
          base += ["--model", model] if model && !model.empty?
          base
        when "codex"
          base = ["codex", "exec", "--json", "--skip-git-repo-check", "--dangerously-bypass-approvals-and-sandbox"]
          base += ["--model", model] if model && !model.empty?
          base << prompt_text
          base
        when "agy"
          base = ["agy", "-p", prompt_text, "--dangerously-skip-permissions", "--disable-slash-commands", "--output-format", "stream-json"]
          base += ["--model", model] if model && !model.empty?
          base
        else
          abort "Unknown driver: #{driver} (use claude, codex, or agy)"
        end

  t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  status = nil
  File.open(stream_path, "w") do |f|
    Open3.popen2e(env, "timeout", timeout_s.to_s, *cmd, chdir: workspace) do |stdin, stdout_err, wait_thr|
      stdin.close
      stdout_err.each_line { |l| f.write(l); f.flush }
      status = wait_thr.value
    end
  end
  elapsed = (Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0).round(2)
  [status&.exitstatus || 1, elapsed]
end

def evaluate_submission(task, phase, seed, arm_cfg, tools, workspace)
  build_cmd = expand_cmd(arm_cfg["build_cmd"], tools)
  t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  build_out, build_st = Open3.capture2e("timeout", "120", "bash", "-c", build_cmd, chdir: workspace)
  build_s = (Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0).round(3)

  unless build_st.success?
    return {
      build_ok: false,
      build_seconds: build_s,
      build_error: build_out.lines.first(5).join.strip[0, 500],
      passed: false,
      oracle: nil,
      perf: nil
    }
  end

  run_cmd = Shellwords.split(expand_cmd(arm_cfg["run_cmd"], tools))
  oracle_path = File.join(ROOT, "tasks", task, "oracle.rb")
  out, err, st = Open3.capture3("ruby", oracle_path, phase, seed.to_s, "--", *run_cmd, chdir: workspace)
  parsed = JSON.parse(out) rescue { "ok" => false, "raw_out" => out[0, 300], "raw_err" => err[0, 300] }
  {
    build_ok: true,
    build_seconds: build_s,
    build_error: nil,
    passed: st.success? && parsed["ok"] == true,
    oracle: parsed,
    perf: parsed["perf"]
  }
end

def prepare_workspace(workspace, arm_name, arm_cfg)
  skill_meta = { sha256: nil, bytes: 0 }
  if arm_cfg["skill"]
    skill_src = File.join(ROOT, arm_cfg["skill"])
    abort "Missing skill file for #{arm_name}: #{skill_src}" unless File.exist?(skill_src)
    FileUtils.cp(skill_src, File.join(workspace, "SKILL.md"))
    skill_meta = { sha256: Digest::SHA256.file(skill_src).hexdigest, bytes: File.size(skill_src) }
  end

  if arm_name == "blood"
    File.write(File.join(workspace, "package.blood"), <<~BLOOD)
      Package {
          name: "app"
          version: "0.1.0"
          entry: "app.main"
      }
    BLOOD
  elsif arm_name == "go"
    File.write(File.join(workspace, "go.mod"), "module app\n\ngo 1.24\n")
  end

  skill_meta
end

def build_prompt(task, phase, arm_cfg, tools)
  note = expand_cmd(arm_cfg["prompt_note"], tools)
  if phase == "phase1"
    spec = File.read(File.join(ROOT, "tasks", task, "prompt.md"))
    "#{spec}\n## Language Instructions\n\n#{note}\n\nVerify your solution against the public example before finishing.\n"
  else
    chg = File.read(File.join(ROOT, "tasks", task, "change.md"))
    "#{chg}\n## Language Instructions\n\n#{note}\n\nModify the existing solution in place and verify before finishing.\n"
  end
end

opts = {
  arms: %w[rust emery-skill ruby blood],
  tasks: %w[logstats scheduler expr],
  blocks: 3,
  seed: 817,
  eval_seed: 2026,
  driver: "codex",
  model: nil,
  timeout: 240,
  label: "v1",
  emery: nil,
  phase2: false,
  jobs: 1,
  dry_run: false
}

OptionParser.new do |o|
  o.banner = "Usage: ruby bin/run_bench.rb [options]"
  o.on("--arms LIST") { |v| opts[:arms] = v.split(",") }
  o.on("--tasks LIST") { |v| opts[:tasks] = v.split(",") }
  o.on("--blocks N", Integer) { |v| opts[:blocks] = v }
  o.on("--seed N", Integer) { |v| opts[:seed] = v }
  o.on("--eval-seed N", Integer) { |v| opts[:eval_seed] = v }
  o.on("--driver NAME") { |v| opts[:driver] = v }
  o.on("--model NAME") { |v| opts[:model] = v }
  o.on("--timeout SEC", Integer) { |v| opts[:timeout] = v }
  o.on("--label NAME") { |v| opts[:label] = v }
  o.on("--emery PATH") { |v| opts[:emery] = v }
  o.on("--phase2") { opts[:phase2] = true }
  o.on("--jobs N", Integer) { |v| opts[:jobs] = [v, 1].max }
  o.on("--dry-run") { opts[:dry_run] = true }
end.parse!

tools = tool_paths(opts[:emery])
opts[:arms].each { |a| abort "Unknown arm: #{a}" unless ARMS_CFG.key?(a) }

draw = Draw.new(opts[:seed])
schedule = []
opts[:tasks].each do |task|
  opts[:blocks].times do |b|
    order = draw.shuffle(opts[:arms].dup)
    order.each_with_index do |arm, pos|
      schedule << { task: task, block: b + 1, position: pos + 1, arm: arm }
    end
  end
end

if opts[:dry_run]
  puts "Schedule (#{schedule.size} runs, jobs=#{opts[:jobs]}, seed=#{opts[:seed]}, eval_seed=#{opts[:eval_seed]}):"
  schedule.each { |s| puts "  block=#{s[:block]} pos=#{s[:position]} task=#{s[:task]} arm=#{s[:arm]}" }
  exit 0
end

FileUtils.mkdir_p(RESULTS_DIR)
FileUtils.mkdir_p(RUNS_DIR)

# Cache toolchain versions up front
versions = {}
opts[:arms].each do |a|
  out, = Open3.capture2e("bash", "-c", expand_cmd(ARMS_CFG[a]["version_cmd"], tools))
  versions[a] = out.lines.first&.strip || "unknown"
end

queue = Queue.new
schedule.each_with_index { |item, idx| queue << [item, idx + 1] }
io_mutex = Mutex.new
total_runs = schedule.size

workers = opts[:jobs].times.map do
  Thread.new do
    loop do
      pair = begin
        queue.pop(true)
      rescue ThreadError
        break
      end
      item, num = pair
      arm_name = item[:arm]
      arm_cfg = ARMS_CFG[arm_name]
      task = item[:task]
      run_id = "#{Time.now.utc.strftime('%Y%m%d-%H%M%S')}-#{opts[:label]}-#{task}-#{arm_name}-b#{item[:block]}-#{SecureRandom.hex(2)}"
      run_dir = File.join(RUNS_DIR, run_id)
      workspace = File.join(run_dir, "workspace")
      FileUtils.mkdir_p(workspace)

      skill_meta = prepare_workspace(workspace, arm_name, arm_cfg)
      io_mutex.synchronize { puts "[#{num}/#{total_runs}] START #{run_id} (#{opts[:driver]})" }

      phases = opts[:phase2] ? %w[phase1 phase2] : %w[phase1]
      phases.each do |phase|
        prompt = build_prompt(task, phase, arm_cfg, tools)
        File.write(File.join(run_dir, "#{phase}_prompt.md"), prompt)
        stream_path = File.join(run_dir, "#{phase}_stream.jsonl")

        exit_code, agent_s = run_agent(opts[:driver], opts[:model], workspace, prompt, stream_path, opts[:timeout], tools)
        usage = parse_stream_usage(stream_path, opts[:driver])
        eval_res = evaluate_submission(task, phase, opts[:eval_seed] + item[:block], arm_cfg, tools, workspace)
        owned = measure_owned_code(workspace, arm_cfg)
        model_used = opts[:model] || usage[:model_seen] || "default"

        record = {
          run_id: run_id,
          label: opts[:label],
          timestamp: Time.now.utc.iso8601,
          task: task,
          phase: phase,
          block: item[:block],
          position: item[:position],
          schedule_seed: opts[:seed],
          eval_seed: opts[:eval_seed] + item[:block],
          arm: arm_name,
          driver: opts[:driver],
          model: model_used,
          toolchain_version: versions[arm_name],
          skill_sha256: skill_meta[:sha256],
          skill_bytes: skill_meta[:bytes],
          agent_exit_code: exit_code,
          agent_seconds: agent_s,
          input_tokens: usage[:input],
          output_tokens: usage[:output],
          cache_read_tokens: usage[:cache_read],
          cache_write_tokens: usage[:cache_write],
          notional_usd: usage[:reported_usd] || compute_notional_usd(model_used, usage),
          tool_calls: usage[:tool_calls],
          compile_attempts: usage[:compile_attempts],
          compile_failures: usage[:compile_failures],
          build_ok: eval_res[:build_ok],
          build_seconds: eval_res[:build_seconds],
          build_error: eval_res[:build_error],
          passed: eval_res[:passed],
          oracle: eval_res[:oracle],
          perf: eval_res[:perf],
          owned: owned
        }

        io_mutex.synchronize do
          File.open(LEDGER, "a") { |f| f.puts(JSON.generate(record)) }
          st_str = eval_res[:passed] ? "PASS" : (eval_res[:build_ok] ? "FAIL(oracle)" : "FAIL(build)")
          pf_str = eval_res[:perf] ? " #{eval_res[:perf]['median_ms']}ms/#{eval_res[:perf]['peak_rss_kb']}KB" : ""
          puts "  [#{num}/#{total_runs}] #{task}/#{arm_name}/b#{item[:block]} #{phase}: #{st_str} #{agent_s}s | out=#{usage[:output]}tok in=#{usage[:input]}tok | owned=#{owned[:lex_tokens]}tok (#{owned[:sloc]}L)#{pf_str}"
        end

        break unless eval_res[:passed]
      end
    end
  end
end

workers.each(&:join)
puts "Done! Ledger updated: #{LEDGER}"
