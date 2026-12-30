# frozen_string_literal: true

# Hidden black-box oracle and runtime benchmark for `kvstore`.
# Tests persistence across restarts, WAL corruption recovery, compaction,
# Phase 2 TTLs and prefix SCAN, and a 20,000-op runtime stress workload.
#
# Usage:
#   ruby oracle.rb phase1|phase2|public SEED -- CMD [ARGS...]

require "json"
require "open3"
require "tmpdir"
require_relative "../../bin/draw"

MASK64 = (1 << 64) - 1
FNV_OFFSET = 0xcbf29ce484222325
FNV_PRIME = 0x00000100000001b3

def fnv1a_hex(str)
  h = FNV_OFFSET
  str.each_byte do |b|
    h = ((h ^ b) * FNV_PRIME) & MASK64
  end
  format("%016x", h)
end

def wal_line(payload)
  "#{fnv1a_hex(payload)}|#{payload}\n"
end

def simulate(state, cmds, allow_p2:)
  now = 0
  out = []
  live = ->(k) {
    entry = state[k]
    return nil unless entry
    val, exp = entry
    return nil if exp && now >= exp
    val
  }
  prune = -> { state.delete_if { |_, (_, exp)| exp && now >= exp } }

  cmds.each_line do |raw|
    line = raw.strip
    next if line.empty? || line.start_with?("#")
    parts = line.split(" ")
    case parts[0]
    when "TIME"
      now = parts[1].to_i if allow_p2
    when "PUT"
      state[parts[1]] = [parts[2], nil]
      out << "OK"
    when "PUTEX"
      if allow_p2
        ttl = parts[2].to_i
        state[parts[1]] = [parts[3], now + ttl]
        out << "OK"
      end
    when "GET"
      v = live.call(parts[1])
      out << (v ? v : "NOT_FOUND")
    when "DEL"
      if live.call(parts[1])
        state.delete(parts[1])
        out << "DELETED"
      else
        state.delete(parts[1])
        out << "NOT_FOUND"
      end
    when "COUNT"
      prune.call
      out << state.size.to_s
    when "COMPACT"
      prune.call
      out << "COMPACTED #{state.size}"
    when "SCAN"
      if allow_p2
        prune.call
        pref = parts[1]
        matches = state.keys.select { |k| k.start_with?(pref) }.sort
        out << (matches.empty? ? "EMPTY" : matches.map { |k| "#{k}=#{state[k][0]}" }.join(" "))
      end
    end
  end
  "#{out.join("\n")}\n"
end

def generate_stress(draw, ops, allow_p2:)
  lines = []
  keys = (0...400).map { |i| format("ns%d:k%03d", i % 8, i) }
  now = 0
  lines << "TIME 0" if allow_p2
  ops.times do |i|
    if allow_p2 && (i % 500 == 0)
      now += 100
      lines << "TIME #{now}"
    end
    r = draw.between(0, 19)
    k = draw.pick(keys)
    if r < 7
      lines << "PUT #{k} v#{draw.between(1, 9999)}"
    elsif allow_p2 && r < 11
      lines << "PUTEX #{k} #{draw.between(50, 500)} ev#{draw.between(1, 9999)}"
    elsif r < 15
      lines << "GET #{k}"
    elsif r < 18
      lines << "DEL #{k}"
    elsif allow_p2 && r == 18
      lines << "SCAN ns#{draw.between(0, 7)}:"
    else
      lines << "COUNT"
    end
  end
  lines << "COMPACT"
  "#{lines.join("\n")}\n"
end

def measure_perf(cmd, wal_path, cmd_path)
  py = <<~PY
    import os, resource, subprocess, sys, time
    wal, cmds = sys.argv[1], sys.argv[2]
    prog = sys.argv[3:]
    if os.path.exists(wal): os.remove(wal)
    t0 = time.perf_counter()
    p = subprocess.run(prog + [wal, cmds], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    dt = time.perf_counter() - t0
    rss_kb = resource.getrusage(resource.RUSAGE_CHILDREN).ru_maxrss
    print(f"{p.returncode} {dt:.6f} {rss_kb}")
  PY
  times = []
  rss = 0
  3.times do
    out, _, st = Open3.capture3("python3", "-c", py, wal_path, cmd_path, *cmd)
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
  allow_p2 = (phase == "phase2")

  passed = 0
  total = 0
  failed_case = nil
  perf = nil

  Dir.mktmpdir do |dir|
    # Case 1: Public example
    total += 1
    wal1 = File.join(dir, "c1.wal")
    c1 = "PUT alpha 100\nPUT beta 200\nGET alpha\nDEL alpha\nGET alpha\nCOUNT\nCOMPACT\n"
    f1 = File.join(dir, "c1.cmds")
    File.write(f1, c1)
    out, err, st = Open3.capture3("timeout", "10", *cmd, wal1, f1)
    exp = simulate({}, c1, allow_p2: allow_p2)
    if st.success? && err.empty? && out == exp
      passed += 1
    else
      failed_case = { name: "public_example", exit_code: st.exitstatus, stderr: err[0, 200], expected: exp[0, 200], actual: out[0, 200] }
    end

    # Case 2: Persistence across restart + compaction verification
    if failed_case.nil? && phase != "public"
      total += 1
      c2 = "GET beta\nGET alpha\nPUT gamma 300\nCOUNT\n"
      f2 = File.join(dir, "c2.cmds")
      File.write(f2, c2)
      out, err, st = Open3.capture3("timeout", "10", *cmd, wal1, f2)
      exp2 = "200\nNOT_FOUND\nOK\n2\n"
      if st.success? && err.empty? && out == exp2
        passed += 1
      else
        failed_case = { name: "persistence_restart", exit_code: st.exitstatus, stderr: err[0, 200], expected: exp2, actual: out[0, 200] }
      end
    end

    # Case 3: Crash recovery (corrupted trailing WAL lines ignored)
    if failed_case.nil? && phase != "public"
      total += 1
      wal3 = File.join(dir, "c3.wal")
      File.write(wal3, wal_line("P|keep|yes") + "deadbeef00000000|P|corrupt|no\n" + wal_line("P|after_corrupt|ignored"))
      c3 = "GET keep\nGET corrupt\nGET after_corrupt\nPUT fresh 1\nCOUNT\n"
      f3 = File.join(dir, "c3.cmds")
      File.write(f3, c3)
      out, err, st = Open3.capture3("timeout", "10", *cmd, wal3, f3)
      exp3 = "yes\nNOT_FOUND\nNOT_FOUND\nOK\n2\n"
      if st.success? && err.empty? && out == exp3
        passed += 1
      else
        failed_case = { name: "wal_crash_recovery", exit_code: st.exitstatus, stderr: err[0, 200], expected: exp3, actual: out[0, 200] }
      end
    end

    # Case 4: Phase 2 TTL + SCAN + persistence across restart
    if failed_case.nil? && allow_p2
      total += 1
      wal4 = File.join(dir, "c4.wal")
      c4a = "TIME 100\nPUTEX usr:1 50 alice\nPUTEX usr:2 200 bob\nPUT usr:3 carol\nSCAN usr:\nTIME 150\nGET usr:1\nGET usr:2\nSCAN usr:\nCOMPACT\n"
      f4a = File.join(dir, "c4a.cmds")
      File.write(f4a, c4a)
      st4 = {}
      exp4a = simulate(st4, c4a, allow_p2: true)
      out, err, st = Open3.capture3("timeout", "10", *cmd, wal4, f4a)
      if st.success? && err.empty? && out == exp4a
        passed += 1
      else
        failed_case = { name: "p2_ttl_scan", exit_code: st.exitstatus, stderr: err[0, 200], expected: exp4a[0, 300], actual: out[0, 300] }
      end

      if failed_case.nil?
        total += 1
        c4b = "TIME 250\nGET usr:2\nGET usr:3\nTIME 300\nGET usr:2\nSCAN usr:\nSCAN nope:\n"
        f4b = File.join(dir, "c4b.cmds")
        File.write(f4b, c4b)
        exp4b = simulate(st4, c4b, allow_p2: true)
        out, err, st = Open3.capture3("timeout", "10", *cmd, wal4, f4b)
        if st.success? && err.empty? && out == exp4b
          passed += 1
        else
          failed_case = { name: "p2_ttl_restart", exit_code: st.exitstatus, stderr: err[0, 200], expected: exp4b[0, 300], actual: out[0, 300] }
        end
      end
    end

    # Case 5: Randomized correctness + 15,000-op stress perf benchmark
    if failed_case.nil? && phase != "public"
      total += 1
      wal5 = File.join(dir, "c5.wal")
      c5 = generate_stress(draw, 400, allow_p2: allow_p2)
      f5 = File.join(dir, "c5.cmds")
      File.write(f5, c5)
      exp5 = simulate({}, c5, allow_p2: allow_p2)
      out, err, st = Open3.capture3("timeout", "10", *cmd, wal5, f5)
      if st.success? && err.empty? && out == exp5
        passed += 1
      else
        failed_case = { name: "random_ops", exit_code: st.exitstatus, stderr: err[0, 200], expected: exp5[0, 200], actual: out[0, 200] }
      end

      if failed_case.nil?
        perf_wal = File.join(dir, "perf.wal")
        perf_cmds = File.join(dir, "perf.cmds")
        File.write(perf_cmds, generate_stress(Draw.new(seed + 4000), 3_000, allow_p2: allow_p2))
        perf = measure_perf(cmd, perf_wal, perf_cmds)
      end
    end
  end

  result = { phase: phase, passed: passed, total: total, ok: failed_case.nil?, failure: failed_case, perf: perf }
  puts JSON.generate(result)
  exit(failed_case.nil? ? 0 : 1)
end
