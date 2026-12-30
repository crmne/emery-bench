#!/usr/bin/env ruby
# frozen_string_literal: true

# Reproducible toolchain setup for benchmarks/agents/.
# Downloads and pins Blood (v0.0.28 + SHA256 verification + official SKILL.md)
# into benchmarks/agents/.cache/toolchains/, and verifies Rust, Ruby, Emery, and Rattle.
#
# Usage:
#   ruby benchmarks/agents/setup_toolchains.rb [--emery PATH] [--install-blood] [--check]

require "digest"
require "fileutils"
require "json"
require "open3"
require "rbconfig"

ROOT = File.expand_path("..", __dir__)
CACHE = File.join(ROOT, ".cache", "toolchains")

BLOOD_VERSION = "0.0.28"
BLOOD_TAG = "v#{BLOOD_VERSION}"
BLOOD_REPO = "anomalyco/blood"

def arch_name
  case RbConfig::CONFIG["host_cpu"]
  when /x86_64|amd64/i then "x86_64"
  when /aarch64|arm64/i then "arm64"
  else abort "Unsupported CPU architecture: #{RbConfig::CONFIG['host_cpu']}"
  end
end

def os_name
  case RbConfig::CONFIG["host_os"]
  when /linux/i then "linux"
  when /darwin/i then "macos"
  else abort "Unsupported OS: #{RbConfig::CONFIG['host_os']}"
  end
end

def capture_ok(*cmd)
  out, status = Open3.capture2e(*cmd)
  [status.success?, out.strip]
end

def install_blood
  dir = File.join(CACHE, "blood")
  bin_path = File.join(dir, "bin", "blood")
  skill_path = File.join(dir, "SKILL.md")
  FileUtils.mkdir_p(dir)

  asset = "blood-#{BLOOD_VERSION}-#{os_name}-#{arch_name}.tar.gz"
  tarball = File.join(dir, asset)
  sums_file = File.join(dir, "SHA256SUMS.txt")

  unless File.executable?(bin_path)
    puts "Downloading Blood #{BLOOD_TAG} (#{asset})..."
    url_base = "https://github.com/#{BLOOD_REPO}/releases/download/#{BLOOD_TAG}"
    ok1, out1 = capture_ok("curl", "-fsSL", "#{url_base}/SHA256SUMS.txt", "-o", sums_file)
    abort "Failed to download Blood SHA256SUMS.txt: #{out1}" unless ok1

    ok2, out2 = capture_ok("curl", "-fsSL", "#{url_base}/#{asset}", "-o", tarball)
    abort "Failed to download #{asset}: #{out2}" unless ok2

    expected = File.readlines(sums_file).find { |l| l.include?(asset) }&.split&.first
    abort "Asset #{asset} not found in SHA256SUMS.txt" unless expected
    actual = Digest::SHA256.file(tarball).hexdigest
    abort "SHA256 mismatch for #{asset}: expected #{expected}, got #{actual}" unless actual == expected

    puts "Verified SHA256: #{actual}"
    ok3, out3 = capture_ok("tar", "-xzf", tarball, "-C", dir)
    abort "Failed to extract #{asset}: #{out3}" unless ok3

    # Locate extracted blood binary if nested
    unless File.executable?(bin_path)
      found = Dir.glob(File.join(dir, "**", "blood")).find { |p| File.file?(p) && File.executable?(p) }
      abort "Could not locate extracted blood binary in #{dir}" unless found
      FileUtils.mkdir_p(File.join(dir, "bin"))
      FileUtils.ln_sf(found, bin_path) unless found == bin_path
    end
  end

  unless File.exist?(skill_path)
    puts "Downloading Blood SKILL.md (#{BLOOD_TAG})..."
    raw_url = "https://raw.githubusercontent.com/#{BLOOD_REPO}/#{BLOOD_TAG}/skills/blood/SKILL.md"
    ok, out = capture_ok("curl", "-fsSL", raw_url, "-o", skill_path)
    abort "Failed to download Blood SKILL.md: #{out}" unless ok
  end

  ok, ver = capture_ok(bin_path, "--version")
  puts "Blood ready: #{ok ? ver : 'installed'} (#{bin_path})"
  puts "Blood skill: #{skill_path} (#{File.size(skill_path)} bytes, sha256=#{Digest::SHA256.file(skill_path).hexdigest[0, 12]})"
end

def check_all(emery_path)
  puts "=== Toolchain Check ==="
  emery = emery_path || File.join(ROOT, "target", "release", "emery")
  blood = File.join(CACHE, "blood", "bin", "blood")
  rattle = ENV["RATTLE_BIN"] || File.join(CACHE, "rattle", "build", "rattle")

  checks = [
    ["rust", %w[rustc --version]],
    ["ruby", %w[ruby --version]],
    ["clang", %w[clang --version]],
    ["emery", [emery, "--version"]],
    ["blood", [blood, "--version"]],
    ["rattle", [rattle, "--version"]],
    ["claude", %w[claude --version]],
    ["codex", %w[codex --version]]
  ]

  checks.each do |name, cmd|
    if cmd.first.start_with?("/") && !File.executable?(cmd.first)
      puts format("  %-10s MISSING (%s)", name, cmd.first)
    else
      ok, out = capture_ok(*cmd)
      line = out.lines.first&.strip || "(no output)"
      puts format("  %-10s %s %s", name, ok ? "OK     " : "ERR    ", line)
    end
  end

  unless File.executable?(rattle)
    puts ""
    puts "Note on Rattle: anthropics/rattle ships no prebuilt binaries and requires"
    puts "x86-64 Linux (AVX2), 32 GiB RAM, Bazelisk, and a 4-6h self-hosting bootstrap."
    puts "To enable the rattle arm, bootstrap anthropics/rattle and set RATTLE_BIN=/path/to/rattle."
  end
end

emery_path = nil
do_blood = false
args = ARGV.dup
while (arg = args.shift)
  case arg
  when "--emery" then emery_path = args.shift
  when "--install-blood" then do_blood = true
  when "--check" then nil
  end
end

install_blood if do_blood
check_all(emery_path)
