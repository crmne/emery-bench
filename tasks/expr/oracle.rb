# frozen_string_literal: true

# Hidden black-box oracle and runtime benchmark for `expr`.
#
# Usage:
#   ruby oracle.rb phase1|phase2|public SEED -- CMD [ARGS...]

require "json"
require "open3"
require "tmpdir"
require_relative "../../bin/draw"

class EvalErr < StandardError; end

class Parser
  KEYWORDS = %w[true false if then else].freeze

  def initialize(src, env, allow_p2:)
    @tokens = tokenize(src)
    @pos = 0
    @env = env
    @allow_p2 = allow_p2
  end

  def tokenize(s)
    toks = []
    i = 0
    n = s.length
    while i < n
      c = s[i]
      if c =~ /\s/
        i += 1
      elsif s[i, 2] =~ /\A(\|\||&&|==|!=|<=|>=)\z/
        toks << [:op, s[i, 2]]
        i += 2
      elsif "+-*/%()!,<>".include?(c)
        toks << [:op, c]
        i += 1
      elsif c =~ /\d/
        j = i
        j += 1 while j < n && s[j] =~ /\d/
        toks << [:int, s[i...j].to_i]
        i = j
      elsif c =~ /[A-Za-z_]/
        j = i
        j += 1 while j < n && s[j] =~ /[A-Za-z0-9_]/
        w = s[i...j]
        toks << (KEYWORDS.include?(w) ? [:kw, w] : [:ident, w])
        i = j
      else
        raise EvalErr, "bad char"
      end
    end
    toks << [:eof, nil]
    toks
  end

  def peek = @tokens[@pos]
  def consume = (@pos += 1; @tokens[@pos - 1])

  def match_op?(op)
    if peek == [:op, op]
      @pos += 1
      true
    else
      false
    end
  end

  def match_kw?(kw)
    if peek == [:kw, kw]
      @pos += 1
      true
    else
      false
    end
  end

  def parse_full
    val = parse_expr(true)
    raise EvalErr, "trailing" unless peek[0] == :eof
    val
  end

  def parse_expr(exec)
    if @allow_p2 && match_kw?("if")
      cond = parse_expr(exec)
      raise EvalErr, "expected then" unless match_kw?("then")
      if exec
        raise EvalErr, "cond not bool" unless cond.is_a?(TrueClass) || cond.is_a?(FalseClass)
        t_val = parse_expr(cond)
        raise EvalErr, "expected else" unless match_kw?("else")
        e_val = parse_expr(!cond)
        return cond ? t_val : e_val
      else
        parse_expr(false)
        raise EvalErr, "expected else" unless match_kw?("else")
        parse_expr(false)
        return nil
      end
    end
    parse_or(exec)
  end

  def parse_or(exec)
    left = parse_and(exec)
    while match_op?("||")
      if exec
        raise EvalErr, "or bool" unless left == true || left == false
        if left
          parse_and(false)
          left = true
        else
          right = parse_and(true)
          raise EvalErr, "or bool" unless right == true || right == false
          left = right
        end
      else
        parse_and(false)
      end
    end
    left
  end

  def parse_and(exec)
    left = parse_eq(exec)
    while match_op?("&&")
      if exec
        raise EvalErr, "and bool" unless left == true || left == false
        if !left
          parse_eq(false)
          left = false
        else
          right = parse_eq(true)
          raise EvalErr, "and bool" unless right == true || right == false
          left = right
        end
      else
        parse_eq(false)
      end
    end
    left
  end

  def parse_eq(exec)
    left = parse_cmp(exec)
    while peek == [:op, "=="] || peek == [:op, "!="]
      op = consume[1]
      right = parse_cmp(exec)
      if exec
        l_int = left.is_a?(Integer)
        r_int = right.is_a?(Integer)
        raise EvalErr, "eq type" unless l_int == r_int
        left = (op == "==") ? (left == right) : (left != right)
      end
    end
    left
  end

  def parse_cmp(exec)
    left = parse_add(exec)
    while %w[< <= > >=].include?(peek[1]) && peek[0] == :op
      op = consume[1]
      right = parse_add(exec)
      if exec
        raise EvalErr, "cmp int" unless left.is_a?(Integer) && right.is_a?(Integer)
        left = case op
               when "<" then left < right
               when "<=" then left <= right
               when ">" then left > right
               when ">=" then left >= right
               end
      end
    end
    left
  end

  def parse_add(exec)
    left = parse_mul(exec)
    while peek == [:op, "+"] || peek == [:op, "-"]
      op = consume[1]
      right = parse_mul(exec)
      if exec
        raise EvalErr, "add int" unless left.is_a?(Integer) && right.is_a?(Integer)
        left = (op == "+") ? (left + right) : (left - right)
      end
    end
    left
  end

  def parse_mul(exec)
    left = parse_unary(exec)
    while peek == [:op, "*"] || peek == [:op, "/"] || peek == [:op, "%"]
      op = consume[1]
      right = parse_unary(exec)
      if exec
        raise EvalErr, "mul int" unless left.is_a?(Integer) && right.is_a?(Integer)
        if op == "*"
          left = left * right
        else
          raise EvalErr, "div0" if right == 0
          q = (left.abs / right.abs) * ((left < 0) ^ (right < 0) ? -1 : 1)
          left = (op == "/") ? q : (left - q * right)
        end
      end
    end
    left
  end

  def parse_unary(exec)
    if match_op?("-")
      v = parse_unary(exec)
      return nil unless exec
      raise EvalErr, "neg int" unless v.is_a?(Integer)
      return -v
    elsif match_op?("!")
      v = parse_unary(exec)
      return nil unless exec
      raise EvalErr, "not bool" unless v == true || v == false
      return !v
    end
    parse_primary(exec)
  end

  def parse_primary(exec)
    t, v = consume
    case t
    when :int then v
    when :kw
      return true if v == "true"
      return false if v == "false"
      raise EvalErr, "unexpected kw"
    when :ident
      if @allow_p2 && match_op?("(")
        args = []
        unless match_op?(")")
          loop do
            args << parse_expr(exec)
            break unless match_op?(",")
          end
          raise EvalErr, "expected )" unless match_op?(")")
        end
        return nil unless exec
        raise EvalErr, "arg int" unless args.all? { |a| a.is_a?(Integer) }
        case v
        when "abs"
          raise EvalErr, "arity" unless args.size == 1
          return args[0].abs
        when "min"
          raise EvalErr, "arity" unless args.size == 2
          return args.min
        when "max"
          raise EvalErr, "arity" unless args.size == 2
          return args.max
        when "clamp"
          raise EvalErr, "arity" unless args.size == 3
          raise EvalErr, "lo>hi" if args[1] > args[2]
          return [[args[0], args[1]].max, args[2]].min
        else
          raise EvalErr, "unknown fn"
        end
      end
      return nil unless exec
      raise EvalErr, "undef" unless @env.key?(v)
      @env[v]
    when :op
      raise EvalErr, "expected (" unless v == "("
      val = parse_expr(exec)
      raise EvalErr, "expected )" unless match_op?(")")
      val
    else
      raise EvalErr, "unexpected"
    end
  end
end

def evaluate_script(text, allow_p2:)
  env = {}
  out = []
  text.each_line.with_index(1) do |raw, lineno|
    line = raw.strip
    next if line.empty? || line.start_with?("#")

    begin
      if line.start_with?("set ")
        rest = line[4..]
        idx = rest.index("=")
        raise EvalErr, "no =" unless idx
        name = rest[0...idx].strip
        raise EvalErr, "bad name" unless name.match?(/\A[A-Za-z_][A-Za-z0-9_]*\z/)
        val = Parser.new(rest[(idx + 1)..], env, allow_p2: allow_p2).parse_full
        env[name] = val
      elsif line.start_with?("eval ")
        val = Parser.new(line[5..], env, allow_p2: allow_p2).parse_full
        out << val.to_s
      else
        raise EvalErr, "bad stmt"
      end
    rescue EvalErr
      out << "ERROR line #{lineno}"
    end
  end
  out
end

def generate_script(draw, count, allow_p2:)
  lines = ["set a = 7", "set b = -3", "set c = 12", "set flag = true"]
  vars = %w[a b c]
  count.times do
    a = draw.pick(vars)
    b = draw.pick(vars)
    k = draw.between(-20, 20)
    if allow_p2 && draw.between(0, 2) == 0
      lines << "eval if #{a} > #{b} then clamp(#{a} * 2 + #{k}, -50, 50) else abs(#{b} - #{k}) + min(#{a}, #{b})"
    else
      lines << "eval (#{a} * 3 + #{k}) - #{b} / #{draw.between(1, 5)} + #{a} % #{draw.between(1, 4)}"
    end
  end
  "#{lines.join("\n")}\n"
end

def outputs_match?(expected_lines, actual_text)
  actual_lines = actual_text.split("\n", -1)
  return false unless actual_text.empty? || actual_text.end_with?("\n")
  actual_lines.pop if actual_lines.last == ""
  return false unless actual_lines.size == expected_lines.size
  expected_lines.zip(actual_lines).all? do |exp, act|
    if exp.start_with?("ERROR line ")
      act == exp || act.start_with?("#{exp}:")
    else
      act == exp
    end
  end
end

def measure_perf(cmd, script_path)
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
    out, _, st = Open3.capture3("python3", "-c", py, *cmd, script_path)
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

  sample = <<~TXT
    # config checks
    set x = 10
    set y = 3
    eval x + y * 2
    eval (x + y) * 2 == 26 && !false
    eval false && (1 / 0 == 0)
    eval 10 / 0
    eval unknown_var + 1
  TXT

  cases = [{ name: "public_sample", text: sample }]

  unless phase == "public"
    cases << { name: "neg_div_mod", text: "eval -7 / 2\neval -7 % 2\neval 7 / -2\neval 7 % -2\neval --5\neval !!true\n" }
    cases << { name: "short_circuit_and_types", text: "eval true || (1 / 0 == 0)\neval 1 == true\neval 1 + true\neval !1\nset a = 1 / 0\neval a\n" }
    cases << { name: "random_p1", text: generate_script(draw, 80, allow_p2: false) }
    if allow_p2
      cases << { name: "p2_if_lazy", text: "eval if true then 42 else 1 / 0\neval if false then 1 / 0 else if 2 < 3 then 9 else 8\neval if 1 then 2 else 3\n" }
      cases << { name: "p2_builtins", text: "eval abs(-15)\neval min(9, -2)\neval max(9, -2)\neval clamp(15, 0, 10)\neval clamp(-5, 0, 10)\neval clamp(5, 10, 0)\neval abs(1, 2)\neval foo(1)\n" }
      cases << { name: "random_p2", text: generate_script(draw, 80, allow_p2: true) }
    end
  end

  passed = 0
  failed_case = nil
  perf = nil

  Dir.mktmpdir do |dir|
    cases.each do |c|
      path = File.join(dir, "#{c[:name]}.expr")
      File.write(path, c[:text])
      out, err, st = Open3.capture3("timeout", "10", *cmd, path)
      exp = evaluate_script(c[:text], allow_p2: allow_p2)
      if st.success? && err.empty? && outputs_match?(exp, out)
        passed += 1
      else
        failed_case = { name: c[:name], exit_code: st.exitstatus, stderr: err[0, 200], expected: exp.first(10), actual: out.lines.first(10).map(&:chomp) }
        break
      end
    end

    if failed_case.nil? && phase != "public"
      big_path = File.join(dir, "bench_10k.expr")
      File.write(big_path, generate_script(Draw.new(seed + 3000), 10_000, allow_p2: allow_p2))
      perf = measure_perf(cmd, big_path)
    end
  end

  result = { phase: phase, passed: passed, total: cases.size, ok: failed_case.nil?, failure: failed_case, perf: perf }
  puts JSON.generate(result)
  exit(failed_case.nil? ? 0 : 1)
end
