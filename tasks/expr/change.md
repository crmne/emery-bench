# Phase 2 Change Request: Conditional Expressions and Built-in Functions

Extend your `expr` evaluator with two features:

1. **Conditional expression**: `if <cond> then <then_expr> else <else_expr>`
   - Lowest precedence (below `||`).
   - `<cond>` must evaluate to `Bool` (otherwise a type error).
   - **Lazy branches**: evaluate only the chosen branch (so `if true then 1 else 1 / 0` evaluates to `1` without error).
   - Can be nested and used inside parentheses or anywhere an expression is expected.

2. **Built-in integer functions**:
   - `abs(a)` -> `|a|` (1 `Int` arg)
   - `min(a, b)` -> smaller of `a`, `b` (2 `Int` args)
   - `max(a, b)` -> larger of `a`, `b` (2 `Int` args)
   - `clamp(x, lo, hi)` -> `lo` if `x < lo`, `hi` if `x > hi`, else `x` (3 `Int` args; if `lo > hi`, report an error)
   - Wrong argument count, unknown function name, or non-`Int` argument produces `ERROR line <L>` (with optional `: <detail>`) and continues to the next line.

Keep all Phase 1 behavior unchanged.
