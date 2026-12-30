# frozen_string_literal: true

# Hidden black-box oracle and runtime benchmark for `logstats`.
# Works identically on any executable command (Rust, Emery, Blood, Rattle, Ruby).
#
# Usage:
#   ruby oracle.rb PHASE SEED -- CMD [ARGS...]
#   PHASE: phase1 | phase2 | public

require "json"
require "open3"
require "tmpdir"
require_relative "../../bin/draw"

def parse_log(text, min_ms: 0)
  malformed = 0
  valid = []
  text.each_line do |raw|
    line = raw.strip
    next if line.empty?

    tokens = line.split(" ")
    fields = {}
    bad = false
    tokens.each do |tok|
      idx = tok.index("=")
      if idx.nil? || idx.zero? || idx == tok.length - 1
        bad = true
        break
      end
      k = tok[0...idx]
      v = tok[(idx + 1)..]
      if fields.key?(k)
        bad = true
        break
      end
      fields[k] = v
    end

    if bad || !fields.key?("service") || !fields.key?("status") || !fields.key?("ms") || !fields.key?("path")
      malformed += 1
      next
    end

    unless fields["status"].match?(/\A\d+\z/) && fields["ms"].match?(/\A\d+\z/)
      malformed += 1
      next
    end

    status = fields["status"].to_i
    ms = fields["ms"].to_i
    if status < 100 || status > 599 || ms < 0
      malformed += 1
      next
    end

    valid << [fields["service"], status, ms, fields["path"]] if ms >= min_ms
  end
  [valid, malformed]
end

def expected_output(text, min_ms: 0, top: nil)
  valid, malformed = parse_log(text, min_ms: min_ms)
  by_svc = Hash.new { |h, k| h[k] = [] }
  by_pair = Hash.new { |h, k| h[k] = [0, 0] }

  valid.each do |svc, status, ms, path|
    by_svc[svc] << [status, ms]
    pair = by_pair[[svc, path]]
    pair[0] += ms
    pair[1] += 1
  end

  lines = ["total=#{valid.size} malformed=#{malformed}"]
  by_svc.keys.sort.each do |svc|
    recs = by_svc[svc]
    n = recs.size
    errs = recs.count { |st, _| st >= 500 }
    lat = recs.map { |_, ms| ms }.sort
    p50 = lat[((50 * n + 99) / 100) - 1]
    p95 = lat[((95 * n + 99) / 100) - 1]
    mx = lat.last
    lines << "#{svc} count=#{n} errors=#{errs} p50=#{p50} p95=#{p95} max=#{mx}"
  end

  if top && !valid.empty?
    lines << ""
    ranked = by_pair.sort do |((s1, p1), (sum1, c1)), ((s2, p2), (sum2, c2))|
      cmp = (sum2 * c1) <=> (sum1 * c2)
      cmp != 0 ? cmp : [s1, p1] <=> [s2, p2]
    end
    ranked.first(top).each do |(svc, path), (sum, c)|
      # Half-up rounding to 1 decimal place: (sum * 10 + c / 2) / c
      tenths = (sum * 20 + c) / (2 * c)
      lines << format("top %s %s avg=%d.%d count=%d", svc, path, tenths / 10, tenths % 10, c)
    end
  end

  "#{lines.join("\n")}\n"
end

def generate_log(draw, count)
  services = %w[api auth billing search café-svc]
  paths = %w[/items /login /charge /search /v2/αβ]
  statuses = [200, 200, 200, 201, 400, 404, 500, 502, 503]
  lines = []
  count.times do
    r = draw.between(0, 19)
    if r == 0
      lines << "bad_line_#{draw.between(1, 99)}"
    elsif r == 1
      lines << "service=api status=999 ms=10 path=/x"
    elsif r == 2
      lines << ""
    else
      svc = draw.pick(services)
      st = draw.pick(statuses)
      ms = draw.between(0, 500)
      path = draw.pick(paths)
      fields = ["service=#{svc}", "status=#{st}", "ms=#{ms}", "path=#{path}"]
      fields << "extra=ok" if draw.between(0, 3) == 0
      lines << draw.shuffle(fields).join(" ")
    end
  end
  "#{lines.join("\n")}\n"
end

def run_cmd(cmd, args, timeout_s: 10)
  t0 = Process.clock_gettime(Process::CLOCK_MONOTONIC)
  out, err, status = Open3.capture3("timeout", timeout_s.to_s, *cmd, *args)
  dt = Process.clock_gettime(Process::CLOCK_MONOTONIC) - t0
  [out, err, status, dt]
end

def measure_perf(cmd, log_path)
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
    out, _, status = Open3.capture3("python3", "-c", py, *cmd, log_path)
    next unless status.success?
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

  sample = <<~LOG
    service=api status=200 ms=10 path=/items
    service=api status=500 ms=40 path=/items
    service=api status=200 ms=20 path=/health
    service=api status=503 ms=30 path=/orders
    service=auth status=200 ms=5 path=/login
    broken line without equals
  LOG

  cases = [
    { name: "public_sample", log: sample, args: [], min_ms: 0, top: nil }
  ]

  unless phase == "public"
    cases << { name: "empty_file", log: "", args: [], min_ms: 0, top: nil }
    cases << { name: "all_malformed", log: "foo\nservice=a status=abc ms=1 path=/\nservice=a service=b status=200 ms=1 path=/\nservice=a status=200 ms=-5 path=/\n", args: [], min_ms: 0, top: nil }
    cases << { name: "single_record", log: "path=/x ms=0 status=500 service=solo\n", args: [], min_ms: 0, top: nil }
    cases << { name: "utf8_and_extra", log: "service=café status=200 ms=12 path=/a extra=1\nservice=café status=504 ms=99 path=/b\n", args: [], min_ms: 0, top: nil }
    5.times do |i|
      cases << { name: "random_#{i + 1}", log: generate_log(draw, 40 * (i + 1)), args: [], min_ms: 0, top: nil }
    end

    if phase == "phase2"
      cases << { name: "p2_min_ms", log: sample, args: ["--min-ms", "20"], min_ms: 20, top: nil }
      cases << { name: "p2_top_2", log: sample, args: ["--top", "2"], min_ms: 0, top: 2 }
      cases << { name: "p2_both_after", log: generate_log(draw, 200), args: ["--min-ms", "100", "--top", "3"], min_ms: 100, top: 3, flags_after: true }
      cases << { name: "p2_empty_filtered", log: sample, args: ["--min-ms", "999", "--top", "3"], min_ms: 999, top: 3 }
    end
  end

  passed = 0
  failed_case = nil
  perf = nil

  Dir.mktmpdir do |dir|
    cases.each do |c|
      path = File.join(dir, "#{c[:name]}.log")
      File.write(path, c[:log])
      cli_args = c[:flags_after] ? [path, *c[:args]] : [*c[:args], path]
      out, err, status, = run_cmd(cmd, cli_args)
      exp = expected_output(c[:log], min_ms: c[:min_ms], top: c[:top])
      if status.success? && err.empty? && out == exp
        passed += 1
      else
        failed_case = {
          name: c[:name],
          exit_code: status.exitstatus,
          stderr: err[0, 300],
          expected: exp[0, 300],
          actual: out[0, 300]
        }
        break
      end
    end

    # Also verify missing file exits non-zero with stderr
    if failed_case.nil? && phase != "public"
      _, err, status, = run_cmd(cmd, [File.join(dir, "does_not_exist.log")])
      if status.success? || err.strip.empty?
        failed_case = { name: "missing_file_error", exit_code: status.exitstatus, stderr: err[0, 200] }
      else
        passed += 1
      end
    end

    # Runtime benchmark on 30,000 log lines if all functional checks passed
    if failed_case.nil? && phase != "public"
      big_path = File.join(dir, "bench_30k.log")
      File.write(big_path, generate_log(Draw.new(seed + 1000), 30_000))
      perf = measure_perf(cmd, big_path)
    end
  end

  result = {
    phase: phase,
    passed: passed,
    total: phase == "public" ? cases.size : cases.size + 1,
    ok: failed_case.nil?,
    failure: failed_case,
    perf: perf
  }
  puts JSON.generate(result)
  exit(failed_case.nil? ? 0 : 1)
end
