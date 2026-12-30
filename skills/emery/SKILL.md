---
name: emery
description: Write, port, debug or package Emery (.ey) programs that compile to zero-cost Rust.
---

# Working in Emery

Emery is Rust written as Ruby: concise Ruby syntax and methods, with Rust types, ownership, `Result`, and crates. Zero runtime, zero GC. Write short, idiomatic Ruby with types only where Rust asks.

## Quick example

```ruby
require std::collections::HashMap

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
  def send_to(id: i64) -> Result<(), String>
    return Err("#{@label} is too heavy".to_s) if @weight > 25
    @state = State::Sent(id)
    Ok(())
  end
end

def total(parcels: &[Parcel]) -> usize = parcels.iter().map(&:weight).sum()

parcels = [Parcel.new("tea", 3), Parcel.new("books", 24)]
parcels << Parcel.new("pen")
puts "#{parcels.count(&:heavy?)} heavy, #{total(parcels)} kg"
```

## Avoid these traps

1. **File I/O**: `File.read(path)?` propagates errors (bare `File.read(path)` without `?` is a compile error). To handle `Ok`/`Err` yourself (e.g. print to stderr and exit 1), use `std::fs::read_to_string(path)` or `begin; text = File.read(path)?; rescue => e; warn e; exit 1; end`.
2. **In-place mutation**: `sort` and `reverse` return a new list; write **`list.sort!`** and **`list.reverse!`** to mutate in place.
3. **No `*x` on value bindings**: Blocks over numbers/`&str`, `for k, v in &map`, `when Some(n)`, and `if let Some(n) = &opt` already give the value (`n > 0`, not `*n > 0`). Only dereference explicit `iter()` items or generic `T`.
4. **No `mut` on parameters**: Write `x: &mut Vec<T>` (never `mut x: ...`). Emery infers `mut` for locals mutated with `<<`, `+=`, `.push`, `.push_str`, `.pop`, `.insert`, `.remove`, `.clear`, `.sort!`, `.reverse!`, `.next`, and tuple destructuring.
5. **Top-level script entry**: Top-level statements in `main.ey` become `fn main()`. Never leave a bare `def main` uncalled. Pass `ARGV` (`Vec<String>`) into helpers: `exit run(&ARGV)`.
6. **Stderr & exit**: Use **`warn "msg"`** (`eprintln!`) and `exit 1` at the top level.
7. **Integer casts**: Write `x as u128` / `x as i64` (not `u128(x)`).

## Idiomatic, fast, concise Emery

- **Stay concise**: Use Ruby methods (`split`, `lines`, `map`, `select`, `sort_by`, `group_by`, `tally`, `join`, `strip`, `any?`, `all?`), one-line `def`, `x = a > b ? a : b`, `return if done`, and `"#{k}=#{v}"`.
- **Avoid per-token heap allocations**: In parsers, borrow `&str` slices (`Vec<&str>`) instead of allocating a `String` per token.
- **Types**: Fields and params need types (`&str`, `String`, `&[T]`, `&mut Vec<T>`). Numbers default to `i32`; indices are `usize`. `1..3` is inclusive, `1...3` is exclusive. `/` and `%` truncate toward zero. Chained tuple indexing (`pair.1.0`) works directly.
- **`Option` / `Result`**: `first`, `max`, `find` return `Option` (`val || 0`, `val.unwrap_or(0)`, `if x = find(id)`). Typed `Option<T>` returns/locals auto-wrap plain values. Fallible functions return `Result<T, E>`, propagate with `?`, and end with `Ok(v)` / `Ok(())`.
- **Hashes**: `HashMap` is unordered; use `BTreeMap` or `.keys.sort` for sorted output. `counts = Hash.new(0)` supports `counts[w] += 1`; across methods use `*counts.entry(w).or_insert(0) += 1`.
- **Debug**: Run `emery emit main.ey` if a Rust diagnostic is unclear.
