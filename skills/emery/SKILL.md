---
name: emery
description: Write, port, debug or package Emery (.ey) programs that compile to zero-cost Rust.
---

# Working in Emery

Emery is Rust written as Ruby: Ruby syntax and everyday methods, with Rust's types, ownership, `Result`, and crates. No runtime, no GC. Write concise, idiomatic Ruby with types where Rust asks.

## Quick example (safe to copy)

```ruby
require std::collections::HashMap

const LIMIT: usize = 25

@derive(Clone, Copy, PartialEq)
enum State
  Ready
  Sent(i64)
end

class Parcel
  attr_reader label: String, weight: usize
  state: State = State::Ready

  def initialize(label: &str, weight: usize = 1)
    @label = label.to_s
    @weight = weight
  end

  def heavy? = @weight > 20
  def price -> f64 = heavy? ? 12.5 : 4.0

  def send_to(id: i64) -> Result<(), String>
    return Err("#{@label} is too heavy".to_s) if @weight > LIMIT
    @state = State::Sent(id)
    Ok(())
  end
end

def total(parcels: &[Parcel]) -> usize = parcels.iter().map(&:weight).sum()

parcels = [Parcel.new("tea", 3), Parcel.new("books", 24), Parcel.new("pen")]
parcels << Parcel.new("anvil", 90)
puts "#{parcels.count(&:heavy?)} heavy, #{total(parcels)} kg"
```

## Avoid these common mistakes

1. **In-place list mutation**: `sort` and `reverse` return a new list; write **`list.sort!`** and **`list.reverse!`** to mutate in place.
2. **No `*x` on value bindings**: Blocks over numbers/`&str`, `for k, v in &map`, `when Some(n)`, and `if let Some(n) = &opt` already give the value: write **`n > 0`**, NOT `*n > 0`. Only dereference explicit Rust iterators (`xs.iter()`), foreign enums, or generic `T`.
3. **No `mut` on parameters or inferred locals**: Emery infers `mut` for `<<`, `+=`, `.push`, `.push_str`, `.pop`, `.insert`, `.remove`, `.clear`, `.sort!`, `.reverse!`, `.next`, and tuple destructuring (`a, b = pair`). For mutable parameters, write Rust's `x: &mut Vec<T>` (never `mut x: ...`).
4. **Top-level scripts vs. `def main`**: A script (`main.ey`) runs top-to-bottom from its top-level statements (which become `fn main()`). Do NOT define `def main` and forget to call it, or `rustc` will fail with `E0601`. Pass `ARGV` (`Vec<String>`) into helper functions: `run(&ARGV)`.
5. **Write zero-copy code in parsers and hot loops**: Borrow `&str` slices (`&line[start..end]`, `Vec<&str>`, `line.as_bytes()`, `split_whitespace`) instead of allocating a heap `String` per token (`c.to_s`, `Vec<String>`). Zero-copy Emery compiles to the exact same machine code as fast Rust.
6. **Stderr and exit**: Use **`warn "msg"`** for stderr (compiles to `eprintln!`) and `exit 1` at the top level (`exit run(&ARGV)`).

## Core syntax & types

- **Short forms**: `x = a > b ? a : b`; `return if done`; `def size = @names.length`; `puts "#{name}: #{val}"`; `p val` for debug.
- **Fields & parameters** need types (`&str` to read, `String` to own, `&[T]` for slices, `&mut Vec<T>` to mutate). Defaults infer their type (`limit = 5` -> `i32`).
- **Numbers**: default `i32`; lengths/indices are `usize`. Declare once (`count: usize = 0`, `total: i64 = 0`). `1..3` is inclusive, `1...3` is exclusive. Integer `/` and `%` truncate toward zero (Rust semantics).
- **Chained tuple indexing**: `pair.1.0` works directly, as in Rust.
- **`Option` & `Result`**:
  - `list.first`, `list.max`, `list.find { }` return `Option`: use `val || 0`, `val.unwrap_or(0)`, `if let Some(x) = opt`, or `if x = find(id)`.
  - Typed `Option<T>` returns/locals auto-wrap plain values (`return "ok"` -> `Some(...)`).
  - Fallible functions return `Result<T, E>` and propagate with `?`; end with `Ok(val)` or `Ok(())`.
- **Collections & strings**:
  - `words: Vec<&str> = text.split.collect` gives Ruby methods (`map`, `select`, `reject`, `sort_by`, `group_by`, `uniq`, `zip`, `any?`, `all?`, `reduce`, `join`, `strip`, `upcase`, `tally`).
  - Hashes (`HashMap`) have no guaranteed order; use `BTreeMap` or `.keys.sort` for deterministic order.
  - `counts = Hash.new(0)` supports `counts[word] += 1`; across methods use `*counts.entry(word).or_insert(0) += 1` or `counts.fetch(word, 0)`.
  - `File.read(path)?`, `File.write(path, text)?`, `File.exist?(path)` work directly.
  - `text[1..3]` slices by Unicode scalar values; for byte offsets from `find`/`len()`, use `(&text[at..])`.
- **Classes, enums, traits**:
  - `enum` + `case ... when ... else ... end` for algebraic types.
  - `include Label` implements a trait module; `def to_s` -> `Display`; `def ==(other)` -> `PartialEq`; `include Comparable` with `def <=>(other)` -> `Ord`.
  - Borrowed calls: `def total(xs: &[Item])` is called as `total(xs)`. Write `&mut` explicitly at call sites (`update(&mut xs)`).
- **Debugging**: If a Rust error is unclear, inspect generated Rust with `emery emit main.ey`.
