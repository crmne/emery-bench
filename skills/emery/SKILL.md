---
name: emery
description: Write, port, debug or package Emery (.ey) programs that compile to Rust. Use for Emery syntax, Ruby methods in Emery, Cargo integration and source-mapped diagnostics.
---

# Working in Emery

Emery is Rust written as Ruby: Ruby's syntax and everyday methods, with Rust's types, ownership, `Result` and crates. There is no runtime. Write it as you would write good Ruby, with types where Rust needs them.

## Write the short form

This program compiles as it stands. Everything in it is safe to copy.

```ruby
const LIMIT: usize = 25

enum State
  Ready
  Sent(String)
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

  def status -> String
    case &@state
    when State::Ready then "ready"
    when State::Sent(place) then "sent to #{place}"
    end
  end

  def send_to(place: &str) -> Result<(), String>
    return Err("#{@label} is too heavy") if @weight > LIMIT
    @state = State::Sent(place.to_s)
  end
end

def size(weight: usize) -> &'static str
  case weight
  when 0 then "empty"
  when 1..5 then "small"
  else "large"
  end
end

def total(parcels: &[Parcel]) -> usize = parcels.iter().map(&:weight).sum()

parcels = [Parcel.new("tea", 3), Parcel.new("books", 24), Parcel.new("pen")]
parcels << Parcel.new("anvil", 90)
puts "#{parcels.count(&:heavy?)} heavy, #{total(parcels)} kg"

for parcel in &mut parcels
  if let Err(problem) = parcel.send_to("Rome")
    puts problem
  end
end
parcels.each { |parcel| puts "#{parcel.label}: #{parcel.status}, #{size(parcel.weight)}" }

words: Vec<&str> = "to be or not to be".split.collect
puts words.tally["to"]
longest = words.max_by(&:length).unwrap_or("none")
step = longest.length > 2 ? 5 : 1
left = 12
left -= step while left > step
puts left.between?(1, 5) ? "done" : "more"
```

- A script and `src/main.ey` run from top to bottom, with definitions above the lines that use them. No other file can have code outside of its definitions, except below `if $PROGRAM_NAME == __FILE__` (or `$0`), whose lines count only in the file that is the program. A method doesn't see the variables of the file: pass them on. `?` works there, and an error ends the program with a failure status. For `await`, write an `async def main` with its attribute instead.

- Between two values, write `x = a > b ? a : b`. For one statement, write `return if done` or `total += 1 unless skip`. For a table or a curve, write a `case` with ranges.
- A method with one expression is `def total -> i32 = @prices.sum`. On one line the return type can stay out if the line shows it: `def size = @names.length`. `def names = @names` lends the field, and `def tell = puts title` answers nothing. If the line isn't enough, the error shows what to write. Between `def` and `end`, no `->` means no value.
- Locals need no `let`, no `mut` and mostly no type. Write `mut` only before a value that a method of a library changes, as in `mut line = String.new`.
- Text is `"#{name}: #{price}"`. `p value` prints anything, `puts` what has a text form.

## Say the type where Rust asks

- **Fields and parameters** always have one: `name: &str` to look at a text, `String` to keep it, `&[Parcel]` for a list, `&Parcel` for an object. A default such as `limit = 5` or `limit: 5` stands for `limit: i32 = 5`, and so does a constant from further up. `ORIGIN = Point.new(x: 0, y: 0)`, or `Point.new` if all fields have defaults, needs no type if the values are written. For a class with a parent or a module write `const ORIGIN: Point = …`, or a method if a value is a `String` or a list. No constant can change: `LIMIT.n = 5` and `LIST << 4` are errors, so begin with `limit = LIMIT` or `list = LIST.to_vec`.
- **Numbers** are `i32` unless something says otherwise. Lengths and positions are `usize`. Say it once, where the number starts: `count: usize = 0`, `for x in 0usize...112`, `const LIMIT: usize = 25`. `usize` can't go below zero, so write `a.abs_diff(b)` or `a.saturating_sub(b)`.
- `prices.sum`, `prices.sum { |n| n * 2.0 }` and `items.sum(&:price)` add decimal numbers as Rust does. Ruby's `sum` corrects the rounding. To start from a decimal value, write `prices.reduce(0.5) { |s, n| s + n }`.
- **Lists from iterators**: `words: Vec<&str> = text.split.collect`. With its type written out, Emery knows the list, and Ruby's methods work on it. They work directly on `prices.keys`, `prices.values`, `text.split` and `text.chars`, too: `prices.keys.sort.join(", ")`. `text.split(",")` leaves out the empty parts at the end, as in Ruby, and `text.split(',')` with a `char` is Rust's. `text.lines` keeps the line ends, as in Ruby, and `text.lines()` is Rust's, without them. Sums of a crate's values: `.iter().map { … }.sum::<i32>()`.

## Write this instead

| Ruby | Emery |
| --- | --- |
| `counts[word]` in another method than `counts = Hash.new(0)` | `counts.fetch(word, 0)`, and `*counts.entry(word).or_insert(0) += 1`. A field that starts with `Hash.new(0)`, where it is declared or in `initialize`, keeps its 0 in its class. |
| `list.max`, `list.first`, `list.find { }` | The same, but an `Option`: `list.max \|\| 0`, or `if let Some(x) = list.max`. A list written out has an item: `[page, 1].max` is the number |
| `if value` | `if value.some?`. `value \|\| 3` and `first \|\| second` work where Emery knows that `value` is an `Option`, and `value.unwrap_or(3)` everywhere. |
| `name << "b"`, `name += "b"`, `name.upcase!` on a `&str` | `text = name.to_s` and then `text << "b"` |
| `puts name.strip!`, `name.strip!.upcase` | `name.strip!` in a line of its own, as `upcase!`, `gsub!`, `insert`, `prepend`, and `name[0] = "J"`, or `name.strip` for a new text |
| `if user = find(id)`, `while line = lines.next`, `return unless user = find(id)` | The same, if the right side is an `Option`. With a plain name or field on the right it is an error: `if let Some(name) = &@name`. |
| `text[1..3].upcase`, `text[at..].strip` | The same, in letters. A position from Rust's `find` or `len()` counts bytes: `(&text[at..]).trim()` |
| `letter == "a"`, `when "0".."9"`, `vowels.include?(letter)` for a letter from `chars` | The same. Beside a plain `letter`, the other branch needs `letter.upcase.to_s`, and `letter` a `.to_s` as well |
| `first = text[0]`, then `first.upcase`; `a, b = text.split` | `text[0].upcase` or `(first \|\| "").upcase`; `if let Some((a, b)) = text.split_once(" ")`, or `a, _, b = text.partition(" ")` |
| `xs += [4]`, `first, *rest = xs` | `xs.concat([4])`, `if let Some((first, rest)) = xs.split_first()` |
| `hash.first`, `hash.keys.join(", ")`, `hash.map { … }.first`, `p hash.values`, `hash.detect { … }`, `hash.inspect`, `puts hash` | A hash has no order: `hash.keys.sort.join(", ")`, `hash.sort_by { \|key, value\| key }` for a list of pairs, `p hash` to look at it |
| `left = hash.delete_if { … }`, `hash.sort_by { … }.to_h`, `hash.find { … }` | `hash.delete_if { … }` alone on its line, the list of pairs, `hash.sort_by { \|key, value\| key }.find { … }` |
| `"#{list}"`, `print list` | `"#{list:?}"`. `puts "a", list` prints a line for each item. |
| `odd = (1..9).select { … }`, `squares = (1..9).map { … }` | The same with `.to_a` behind it, if the name is used as a list. What stands directly behind it works as it is: `(1..9).map { … }.join(" ")`. |
| `2 ** 40`, `Integer("5")`, `Float(text)` | `2_i64 ** 40`, `"5".parse::<i32>()?`, `text.parse::<f64>()?` |
| `gets` | `std::io::stdin().read_line(&mut line)` |
| `exit`, `abort` in a method | They work only at the top of a file. Give back a status: `exit run(ARGV)` |
| `ARGV` in a method | It is known only at the top of a file, as a `Vec<String>`. Hand it over: `run(ARGV)` for `def run(words: &[String])` |
| `hello` outside a class | `hello()`. In a class, a bare name calls a method of that class. |
| `x.is_a?(A)`, `Struct.new` | An `enum` and `case`, a `class` or `Data.define(x: i32)`, with methods in its `do … end` that read `x` and not `@x`. `case point`, `in {x: 0, y:}` takes a `Data.define` apart, but no hash and no class |

Other Ruby methods on texts, numbers, lists and hashes work as you know them, without parentheses when they take nothing: `map`, `select`, `reject`, `partition`, `sort_by`, `group_by`, `uniq`, `zip`, `any?`, `all?`, `inject`, `first(2)`, `rotate`, `delete`, `join`, `strip`, `upcase`, `round(2)`, `merge`, `slice`. Emery has to know that the value is a text, a list or a hash. If it doesn't, the methods are Rust's, with parentheses. Every other method is Rust's too.

- `1..3` includes 3 and `1...3` doesn't, everywhere. `7 / 2` is 3 and `-7 / 2` is -3. Hashes have no order.
- `sort`, `reverse`, `sort_by`, `xs + ys` and `xs - ys` return a new list, which borrows everything but numbers. Decimal numbers sort too. `&:name` works wherever a block does, for a reader, a method or a `pub` field. `sort!` changes the list. A list of pairs needs parentheses: `sort_by { |(name, count)| count }`.
- A block over a list of numbers or `&str` gets the values, over anything else references. So do the names in `for name, count in &rows`, `when Late(minutes)`, `if let Some(count) = &row.count` and `count = counts.get("tea") || return`: no `*`. Over an iterator such as `xs.iter()`, for an enum from another crate and for a type parameter you get references: `*x > 1`.

## Errors and ownership

- A method that can fail returns `Result<T, E>` and passes errors on with `?`: `text = std::fs::read_to_string(path)?`. End with `Ok(value)`, or with `Ok(())` below a last line that ends in `?`. `call() rescue 0` replaces an error with a value, and `call() rescue return` leaves the method. `return`, `next` and `break` leave a `begin` as in Ruby, but not an `ensure`. `raise Late.new(5)` is `return Err(…)` in a method with `-> Result`, in a `begin` with a `rescue`, and at the top of a file. Anywhere else it stops the program with `panic!`. `raise Late, "no train"` is `raise Late.new("no train")` if its `initialize` takes one text, and `raise` alone below a `rescue` hands the same error on. In a block such as `map`'s it can't leave the method: use a `for` loop. `rescue std::io::Error => error` at the end of a method, or in `begin … end`, handles the errors of `?` and `raise`. The lines behind its `else` run when nothing was raised, and `retry` below a `rescue` runs the lines above it again.
- Passing a value gives it away, unless the parameter borrows: `def total(parcels: &[Parcel])` is called as `total(parcels)`. Write the `&` yourself for `&T`, `&impl Label` and the methods of a crate. Write `&mut` always, so the call shows the change. Look at who owns a value before you copy it with `clone()`.
- `f &item` lends too, `f & item` is bitwise and. `f(x + y).round` rounds the result, `f (x + y).round` the argument.

## Classes, modules and blocks

- `include Label` takes in a module of methods and constants, `extend` adds class methods, `prepend` wraps a method and goes on with `super`. A module with a typed `def` without a body is a trait. Use `trait` for type parameters. `def self.find` is a class method, and `new(0)` in it makes an object of the class. `private` hides what follows.
- A class without `initialize` takes its fields by name, in its own file: `Point.new(x: 1, y: 2)`. Fields with a default can be left out.
- `def to_s` makes the objects of a class or an enum printable: `puts error`, `"#{error}"`, `errors.join(", ")`. It becomes Rust's `Display`. If its last value is not plainly a text, write `def to_s -> String`. `def ==(other)` compares two objects of a class and becomes `PartialEq`. `other` needs no type and no `is_a?`. Leave out `@derive(PartialEq)` then.
- `def +(other) -> Money`, `-`, `*`, `/`, `%`, `<<`, `[]` and `-@` define the operators of a class, one definition each. On one line the type of the answer can stay out if the line shows it: `def +(other) = Money.new(@cents + other.cents)`. `[]` always needs it. They become `impl Add<&Money> for &Money`, and `a + b` borrows both sides by itself. Where Emery can't see the type of a side, the error says so: write `&a + &b`. A sum of objects needs a start: `prices.sum(Money.new(0))`. `def <<(stop: Stop)` is `push`, and `def [](at: usize) -> &Stop` lends.
- `include Comparable` with `def <=>(other) = [@year, @month] <=> [other.year, other.month]` gives `<`, `>`, `==`, `between?`, `clamp`, `sort`, `max` and `min`. No `@derive(PartialEq, Ord)` next to it. For decimal numbers write `@price.total_cmp(&other.price)`, or sorting is an error.
- `include Enumerable` with `def each(&block) = @stops.each(&block)` gives `map`, `select`, `sort_by`, `sum`, `first`, `count`, `to_a` and the rest of a list's methods. The field has to be a `Vec`, an array or a slice. It becomes `iter` and `IntoIterator for &Route`. An `each` that filters or computes is an error there.
- Open a class again in the same file with `class Cart`, from another one with `class ::Cart`. Fields and `initialize` stay in the first one.
- `module Harbor::Berths` is `module Berths` in `module Harbor`. Its lines write `Harbor::LIMIT`, not `LIMIT`. If `Harbor` is a class, Rust calls it `HarborBerths`.
- Compile-time metaprogramming is Ruby's `define_method`: `%w[open paid].each do |name|` in a class, with `define_method("#{name}?") { @state == name }` in it. The list is written out, or a constant above the loop. `send("#{name}_was")` and `instance_variable_get("@#{name}")` work with the name of the loop. Outside of one, `train.send(:stop)` and `send(:limit=, 3)` need a written name and a class of the program. The block takes parameters as a method does, and a block as `|&block|` with `block&.call(self)`. Loops over the fields and methods that need types have the keyword `comptime`: there, `def "#{name}?" -> bool = @state == "#{name}"` has the name in quotes everywhere. `comptime fields.each do |name|` goes over the fields above it: read and change them as `@"#{name}"`, and call methods as `self."#{name}_was"`, also in a text: `"#{name}: #{@"#{name}"}"`. There is no `eval`, and no `send` with a name that arrives while the program runs.
- In a signature, `FnOnce(i32) -> String` and `Iterator<Item = i32>` need no `impl`. `&block: FnMut(i32)` takes a block for `yield`. Without a `->` nobody takes its last value, so `twice { cups.pop }` is fine. Without a type or without `&block`, a method takes the types from what every `yield` passes, or an error shows the line to write. `def each(&block) = @names.each(&block)` hands the items of a loop on, and `def as_admin(&) = with_role("admin", &)` passes a block on. A block that goes on to a method of your own and gets values needs its type: `&block: FnMut(i32)`. Lambdas are `->(x: i32) { x * 2 }`.
- A framework's macro implements words such as `before_action`. Read the version you have before you assume that a Ruby API exists. A library can ship a guide of its own: `emery skill status` lists those of the project, and `emery skill show NAME` prints one. Install one only when you are asked to.

## Files and commands

- `emery file.ey` runs a script. In a package, use `emery check`, `emery test --test NAME`, `emery run`, `emery build --release`. `emery new NAME` starts one, with `--lib` for a library. Dependencies are Cargo's, in `Cargo.toml`.
- Edit the `.ey` file. The `.rs` file beside it starts with `// @generated by emery` and is written again. Leave Rust without that line alone.
- `require "name"` brings in a library's public names, `require std::sync::Arc` one name, `require_relative "../config/routes"` a file, `autoload "app/*"` a tree of classes. `app/models/user/badge.ey` holds `class User::Badge`, beside `class User` in `app/models/user.ey`, or `class Badge` stands in the body of `class User`. The same goes for a module and for `enum User::State`. Rust calls it `UserBadge`.
- When an error is unclear, read the Rust: `emery emit file.ey`, or `emery emit --project src/file.ey` when other files matter.
- `emery verify file.ey --property 'safe?'` proves a small function on whole numbers for every input, with Lean or Kani. Say what was checked, and count a timeout as not checked.
