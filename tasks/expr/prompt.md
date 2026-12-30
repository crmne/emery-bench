# Task: `expr` (Expression & Filter Language Evaluator)

Build a command-line program that reads a UTF-8 file of variable assignments and expressions, evaluates each expression in order, and prints the results.

## CLI Interface

```text
<program> <path-to-script-file>
```

If no path is given or the file cannot be read, print a non-empty error message to stderr and exit with a non-zero status.

## Input Format

Each non-blank, non-comment (`#...`) line is one of two forms:

1. **Assignment**: `set <name> = <expr>`
   - Evaluates `<expr>` and binds `<name>` (ASCII identifier `[A-Za-z_][A-Za-z0-9_]*`) in the environment. Prints nothing.
2. **Evaluation**: `eval <expr>`
   - Evaluates `<expr>` and prints the result on its own line to stdout:
     - Integer: decimal integer (e.g. `42`, `-7`)
     - Boolean: `true` or `false`

## Expression Grammar & Precedence (lowest to highest)

All integers are signed 64-bit (`i64`). Values are either `Int(i64)` or `Bool(bool)`.

1. Logical OR: `a || b` (short-circuiting; operands must be `Bool`)
2. Logical AND: `a && b` (short-circuiting; operands must be `Bool`)
3. Equality: `a == b`, `a != b` (both `Int` or both `Bool`; comparing `Int` to `Bool` is a type error)
4. Comparison: `a < b`, `a <= b`, `a > b`, `a >= b` (`Int` operands -> `Bool`)
5. Additive: `a + b`, `a - b` (`Int` operands -> `Int`)
6. Multiplicative: `a * b`, `a / b`, `a % b` (`Int` operands -> `Int`, truncated toward zero as in Rust/C; division or modulo by `0` is a runtime error)
7. Unary prefix: `-x` (`Int` -> `Int`), `!x` (`Bool` -> `Bool`)
8. Primary: integer literal, `true`, `false`, variable `<name>`, or parenthesized `(<expr>)`

All binary operators are left-associative.

## Error Handling

On any syntax error, undefined variable, type mismatch, or division/modulo by zero on line `L` (1-indexed physical line number in the file):
- Print `ERROR line <L>` (or `ERROR line <L>: <detail>`) to stdout, **do not abort**, and continue evaluating subsequent lines!
  (Note: the evaluator only checks that an error line starts with `ERROR line <L>`, so keep that exact prefix!)
- An errored `set` leaves `<name>` unchanged.
- Print nothing to stderr on valid file I/O and exit with status 0.

## Public Example

Given `sample.expr`:
```text
# config checks
set x = 10
set y = 3
eval x + y * 2
eval (x + y) * 2 == 26 && !false
eval false && (1 / 0 == 0)
eval 10 / 0
eval unknown_var + 1
```

Expected stdout:
```text
16
true
false
ERROR line 7
ERROR line 8
```
(where lines 7 and 8 may optionally have `: <detail>` after `ERROR line <L>`).
