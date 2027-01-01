# 02 — Values and Types

**Goal:** get comfortable with Blood's basic data types, variables, arithmetic, and conversions.
**Time:** ~45 minutes · [← Previous](../01-hello-blood/README.md) · [Course home](../../README.md) · [Next →](../03-functions-and-control/README.md)

## What you'll learn

- How `let` bindings work (and why there is no `let mut`)
- Integers, floats, booleans, strings, tuples, and constants
- Type annotations, numeric suffixes, and type inference
- Checked arithmetic and `wrapping_*` operations
- Converting between numeric types with `.to_u64()`, `.to_f64()`, and friends

## 1. Variables: `let` is already mutable

```blood
let count = 0        // count is a u64 because of 0
count += 1           // fine: variables are mutable by default
count = count * 2
```

In Blood, `let` creates a **mutable** variable. Writing `let mut count` is a syntax
error — `mut` is used in function parameters and call sites for borrowing (Module 09),
not on local variables.

A `let` can also be annotated with a type:

```blood
let total: u64 = 0
let name: str = "Ada"
let ratio: f64 = 1.5
```

When the compiler can work out the type from the value and how it is used, you can
leave the annotation off.

## 2. The basic types

| Type | Meaning | Examples |
|------|---------|----------|
| `u8`, `u16`, `u32`, `u64` | unsigned integers (0 and up), 8/16/32/64 bits | `0u8`, `42u64` |
| `i8`, `i16`, `i32`, `i64` | signed integers (negative allowed) | `-7i64` |
| `f32`, `f64` | floating-point numbers | `3.14`, `-0.5f32` |
| `bool` | `true` or `false` | `true` |
| `str` | UTF-8 text | `"hello"` |
| `(A, B, ...)` | tuple of values of fixed types | `(2u64, "hi")` |
| `()` | the "unit" type: no useful value | `()` |

There is no `int` or `float` catch-all: you choose the width and signedness. The
default for an unconstrained integer literal is `u64`, and the default float is `f64`
when something forces a choice. For small counters, `u64` is a good default. Use `i64`
when values can go negative.

Character literals like `'a'` are numbers typed by their slot (Module 04 uses them).

## 3. Type annotations and suffixes

Numeric literals can carry a suffix:

```blood
let a = 10u8
let b = 20u64
let pi = 3.14159f64
```

Annotating the slot has the same effect:

```blood
let a: u8 = 10
let total: u64 = 1 + 2
```

Blood can usually infer the type from context (a function's parameter, a variable's
annotation, an operation with a typed value). Sometimes there is nothing to infer it
from, and the compiler reports `untyped_literal`. The fix is always the same: add a
suffix (`1u64`) or annotate the binding (`let n: u64 = 1`).

Mix types only after converting explicitly. Adding a `u64` to a `u32`, or comparing
`u64` and `i64`, needs a conversion.

## 4. Arithmetic

```blood
let sum = 2 + 3          // 5
let diff = 10 - 4        // 6
let product = 6 * 7      // 42
let quotient = 7 / 2     // 3   (integer division truncates toward zero)
let remainder = 7 % 2    // 1
```

- `* / %` bind tighter than `+ -`; use parentheses to be clear.
- On signed integers, `/` truncates toward zero and `%` takes the sign of the left
  operand: `-7i64 / 2 == -3`, `-7i64 % 2 == -1`.
- **Overflow is checked.** `std.u64.MAX + 1` traps at runtime instead of silently
  wrapping. For intentional wrapping use `a.wrapping_add(b)` (and `wrapping_sub`,
  `wrapping_mul`). Checked alternatives that return an error instead of trapping are
  `a.checked_add(b)`, `checked_sub`, `checked_mul`, `checked_div`.
- Division by zero also traps. In real programs you will use `Option`/`fails` to handle
  bad input; Module 08 covers that.
- You can put `@overflow(wrap)` on a function to make its `+ - *` wrap instead of
  trapping. Mentioned for completeness; prefer explicit `wrapping_*` when you need it.

Comments use `//` to the end of the line. There is no `/* ... */`.

## 5. Floats

```blood
let x: f64 = 1.5
let y = x * 2.0 + 0.5      // 3.5
let z = x.abs()            // 1.5
```

- Integer and float types do not mix implicitly: `1 + 2.0` is a type error.
- Convert with `.to_f64()` on integers, and `.to_u64()` / `.to_i64()` on floats (floats
  truncate toward zero and saturate on overflow).
- Floats implement `==`, but floating-point rounding means exact equality is often a
  bad idea. The tests in this course use a tolerance: `(a - b).abs() < 0.0001`.

## 6. Booleans and comparison

```blood
let ok = 3 < 5               // true
let same = "a" == "a"        // true
let different = 1 != 2       // true
let both = ok && same        // true
let either = false || ok     // true
let negated = !ok            // false
```

Comparison operators are `== != < <= > >=`. `&&` and `||` short-circuit: the right side
is not evaluated when the left side already decides the result.

## 7. Tuples

A tuple groups a fixed number of values of possibly different types:

```blood
let pair: (u64, str) = (2, "two")
assert pair.0 == 2
assert pair.1 == "two"

let (count, label) = pair   // destructure in one go
assert count == 2
```

Returning a tuple is a simple way for a function to give back two values:

```blood
pub fn split_time(total_minutes: u64) -> (u64, u64) {
    (total_minutes / 60, total_minutes % 60)
}
```

## 8. Constants

`const` defines a value known at compile time:

```blood
pub const TAX_PERCENT: u64 = 7

pub fn with_tax(cents: u64) -> u64 {
    cents + cents * TAX_PERCENT / 100
}
```

Constants are written in `UPPER_SNAKE_CASE` by convention. Use `pub const` if other
packages should see it.

## 9. Your exercises

Open [`main.blood`](main.blood) — the tests are already there, and the `TODO`s are yours:

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `circle_area(radius: f64) -> f64` | Area of a circle using `3.14159` for pi |
| 2 | `c_to_f(c: f64) -> f64` | Celsius to Fahrenheit: `c * 9.0 / 5.0 + 32.0` |
| 3 | `split_time(total_minutes: u64) -> (u64, u64)` | Return `(hours, minutes)` |
| 4 | `is_even(n: u64) -> bool` | True when `n` is divisible by 2 |
| 5 | `average(a: u64, b: u64) -> f64` | Mean of two integers, as a float |
| 6 | `with_tax(cents: u64) -> u64` | Add 7% (the `TAX_PERCENT` constant), rounding down |
| 7 | `wrap_add(a: u64, b: u64) -> u64` | Add, wrapping around on overflow |

Run them with `./course.sh test 2`.

### Hints

- Exercise 1: `3.14159 * radius * radius`.
- Exercise 2: translate the formula directly; use `9.0` and `5.0`, not `9` and `5`.
- Exercise 3: `total_minutes / 60` for hours, `total_minutes % 60` for minutes; return
  `(hours, minutes)`.
- Exercise 5: convert first: `(a.to_f64() + b.to_f64()) / 2.0`.
- Exercise 6: `cents + cents * TAX_PERCENT / 100`.
- Exercise 7: `a.wrapping_add(b)`.

## Stretch goals

- Write a `pub fn min2(a: i64, b: i64) -> i64` and test it with negative numbers.
- Write `total_cents(dollars: u64, cents: u64) -> u64` returning dollar amount in cents.
- Try `let big = std.u64.MAX; let x = big + 1` in a test and run it. Read the trap
  message (`integer_overflow`); then switch to `wrapping_add` and see it pass.

## Key takeaways

- `let` bindings are mutable; `mut` is for borrows, not declarations.
- Every value has a concrete type; literals often need a suffix or annotation when
  context does not fix the type.
- Overflow, division by zero, and out-of-bounds indexing trap by default.
- Convert numbers explicitly with `.to_f64()`, `.to_u64()`, `.to_i64()`, ... — there is
  no `as` cast.
- Tuples return multiple values; `const` names a compile-time constant.
