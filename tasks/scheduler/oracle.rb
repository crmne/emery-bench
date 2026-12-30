# frozen_string_literal: true

# Hidden black-box oracle and runtime benchmark for `scheduler`.
#
# Usage:
#   ruby oracle.rb phase1|phase2|public SEED -- CMD [ARGS...]

require "json"
require "open3"
require "tmpdir"
require_relative "../../bin/draw"

def solve(text, workers: 1)
  tasks = {}
  text.each_line do |raw|
    line = raw.strip
    next if line.empty? || line.start_with?("#")

    parts = line.split(" ")
    return :invalid unless parts.size >= 4 && parts[0] == "task"

    id = parts[1]
    return :invalid if tasks.key?(id) || id.include?(",")

    prio = nil
    dur = nil
    deps = []
    parts[2..].each do |tok|
      if tok.start_with?("priority=")
        val = tok.sub("priority=", "")
        return :invalid unless val.match?(/\A-?\d+\z/)
        prio = val.to_i
      elsif tok.start_with?("duration=")
        val = tok.sub("duration=", "")
        return :invalid unless val.match?(/\A\d+\z/)
        dur = val.to_i
        return :invalid if dur <= 0
      elsif tok.start_with?("after=")
        val = tok.sub("after=", "")
        deps = val.empty? ? [] : val.split(",")
      else
        return :invalid
      end
    end
    return :invalid if prio.nil? || dur.nil?
    tasks[id] = { id: id, priority: prio, duration: dur, deps: deps.uniq }
  end

  tasks.each_value do |t|
    t[:deps].each { |d| return :invalid unless tasks.key?(d) }
  end

  return "makespan=0\n" if tasks.empty?

  indeg = Hash.new(0)
  dependents = Hash.new { |h, k| h[k] = [] }
  tasks.each do |id, t|
    indeg[id] = t[:deps].size
    t[:deps].each { |d| dependents[d] << id }
  end

  ready = tasks.keys.select { |id| indeg[id] == 0 }
  running = [] # [end_time, id]
  done = []    # [start, end, id]
  t = 0

  loop do
    # Complete tasks finishing at t
    finished, still = running.partition { |et, _| et == t }
    running = still
    finished.each do |_, fid|
      dependents[fid].each do |nxt|
        indeg[nxt] -= 1
        ready << nxt if indeg[nxt] == 0
      end
    end

    # Dispatch ready tasks
    while running.size < workers && !ready.empty?
      ready.sort! { |a, b| [-tasks[a][:priority], a] <=> [-tasks[b][:priority], b] }
      nxt = ready.shift
      et = t + tasks[nxt][:duration]
      running << [et, nxt]
      done << [t, et, nxt]
    end

    break if running.empty?
    t = running.map(&:first).min
  end

  return "CYCLE\n" if done.size < tasks.size

  done.sort_by! { |st, _, id| [st, id] }
  makespan = done.map { |_, et, _| et }.max || 0
  lines = done.map { |st, et, id| "#{id} start=#{st} end=#{et}" }
  lines << "makespan=#{makespan}"
  "#{lines.join("\n")}\n"
end

def generate_dag(draw, n)
  lines = []
  n.times do |i|
    id = format("t%04d", i)
    prio = draw.between(-50, 50)
    dur = draw.between(1, 20)
    deps = []
    if i > 0
      k = draw.between(0, [3, i].min)
      k.times { deps << format("t%04d", draw.between(0, i - 1)) }
      deps.uniq!
    end
    after = deps.empty? ? "" : " after=#{deps.join(',')}"
    lines << "task #{id} priority=#{prio} duration=#{dur}#{after}"
  end
  "#{draw.shuffle(lines).join("\n")}\n"
end

def run_cmd(cmd, args, timeout_s: 10)
  Open3.capture3("timeout", timeout_s.to_s, *cmd, *args)
end

def measure_perf(cmd, graph_path, extra_args)
  py = <<~PY
    import resource, subprocess, sys, time
    cmd = sys.argv[1:]
    t0 = time.perf_counter()
    p = subprocess.run(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    dt = time.perf_counter() - t0
    rss_kb = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
    print(f"{p.returncode} {dt:.6f} {rss_kb}")
  PY
  times = []
  rss = 0
  5.times do
    out, _, st = Open3.capture3("python3", "-c", py, *cmd, *extra_args, graph_path)
    next unless st.success?
    rc, dt, kb = out.strip.split
    return nil unless rc == "0"
    times << dt.to_f
    rss = [rss, kb.to_i].max
  end
  return nil if times.empty?
  times.sort!
  { median_ms: (times[times.size / 2] * 1000.0).round(2), peak_rss_kb: rss }
end

if $PROGRAM_NAME == __FILE__
  sep = ARGV.index("--")
  abort "Usage: ruby oracle.rb phase1|phase2|public SEED -- CMD..." unless sep && sep >= 2
  phase = ARGV[0]
  seed = ARGV[1].to_i
  cmd = ARGV[(sep + 1)..]
  draw = Draw.new(seed)

  sample = <<~TXT
    # build pipeline
    task fetch priority=10 duration=3
    task lint priority=5 duration=2 after=fetch
    task compile priority=20 duration=4 after=fetch
    task test priority=10 duration=5 after=lint,compile
  TXT

  cases = [{ name: "public_sample", text: sample, args: [], workers: 1 }]

  unless phase == "public"
    cases << { name: "empty", text: "# only comments\n\n", args: [], workers: 1 }
    cases << { name: "cycle", text: "task a priority=1 duration=2 after=b\ntask b priority=2 duration=2 after=a\n", args: [], workers: 1 }
    cases << { name: "tie_break", text: "task b priority=5 duration=2\ntask a priority=5 duration=3\ntask c priority=-1 duration=1\n", args: [], workers: 1 }
    cases << { name: "invalid_dep", text: "task a priority=1 duration=2 after=missing\n", args: [], workers: 1 }
    cases << { name: "invalid_dup", text: "task a priority=1 duration=2\ntask a priority=2 duration=3\n", args: [], workers: 1 }
    3.times do |i|
      cases << { name: "random_dag_#{i + 1}", text: generate_dag(draw, 30 * (i + 1)), args: [], workers: 1 }
    end

    if phase == "phase2"
      cases << { name: "p2_sample_w2", text: sample, args: ["--workers", "2"], workers: 2 }
      cases << { name: "p2_dag_w4", text: generate_dag(draw, 80), args: ["--workers", "4"], workers: 4, flags_after: true }
      cases << { name: "p2_cycle_w3", text: "task a priority=1 duration=1 after=b\ntask b priority=1 duration=1 after=a\n", args: ["--workers", "3"], workers: 3 }
    end
  end

  passed = 0
  failed_case = nil
  perf = nil

  Dir.mktmpdir do |dir|
    cases.each do |c|
      path = File.join(dir, "#{c[:name]}.tasks")
      File.write(path, c[:text])
      cli_args = c[:flags_after] ? [path, *c[:args]] : [*c[:args], path]
      out, err, st = run_cmd(cmd, cli_args)
      exp = solve(c[:text], workers: c[:workers])
      if exp == :invalid
        if !st.success? && !err.strip.empty?
          passed += 1
        else
          failed_case = { name: c[:name], expected: "non-zero exit + stderr", exit_code: st.exitstatus, stderr: err[0, 200] }
          break
        end
      elsif st.success? && err.empty? && out == exp
        passed += 1
      else
        failed_case = { name: c[:name], exit_code: st.exitstatus, stderr: err[0, 200], expected: exp[0, 300], actual: out[0, 300] }
        break
      end
    end

    if failed_case.nil? && phase != "public"
      big_path = File.join(dir, "bench_2000.tasks")
      File.write(big_path, generate_dag(Draw.new(seed + 2000), 2000))
      extra = phase == "phase2" ? ["--workers", "8"] : []
      perf = measure_perf(cmd, big_path, extra)
    end
  end

  result = {
    phase: phase,
    passed: passed,
    total: cases.size,
    ok: failed_case.nil?,
    failure: failed_case,
    perf: perf
  }
  puts JSON.generate(result)
  exit(failed_case.nil? ? 0 : 1)
end
