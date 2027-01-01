# 08 — Option, Result and Errors

**Goal:** deal with missing values and failures without crashes, using Blood's typed error handling.
**Time:** ~60 minutes · [← Previous](../07-enums-and-matching/README.md) · [Course home](../../README.md) · [Next →](../09-ownership/README.md)

## What you'll learn

- `Option<T>` for values that may be absent
- Declaring failures in a function's `fails { ... }` row
- Raising with `fail`, propagating with `?`, and defaulting with `??`
- Handling failures with `try { ... } catch { ... }`
- Defining your own error types (structs and enums)
- `defer` and `errdefer` for cleanup

## 1. Two kinds of "it didn't work"

Blood separates two ideas that many languages conflate:

1. **A value might simply not be there.** That is not an error — it is normal. For
   example, looking up a word in a `Map`, or finding the first even number in a list
   that might have none. The type for this is `Option<T>`.
2. **An operation can fail with a specific reason.** Dividing by zero, parsing bad
   input, reading a missing file. For this, functions declare a `fails` row, and
   failures are values of named error types.

Because both are part of the type system, the compiler will not let you forget to
handle them.

## 2. `Option<T>`

`Option<T>` has two variants:

```blood
Some(value)   // there is a T inside
None          // nothing
```

In expressions, write `.Some(x)` or `.None` when the type is known, or
`Option.Some(x)` / `Option.None` if you need to be explicit.

```blood
pub fn first_even(xs: Vec<i64>) -> Option<i64> {
    for x in xs {
        if x % 2 == 0 {
            return .Some(x)
        }
    }
    .None
}

assert first_even([1, 3, 8, 10]) == .Some(8)
assert first_even([1, 3, 5]) == .None
```

### Working with an `Option`

```blood
let x: Option<u64> = .Some(5)
let y: Option<u64> = .None

assert x.is_some()
assert y.is_none()
assert (x ?? 0) == 5           // `??` gives a fallback for .None
assert (y ?? 0) == 0

if x is .Some(v) {
    assert v == 5
}

let sum = match x {
    .Some(v) => v + 1,
    .None => 0,
}
```

- `??` ("default operator") turns an `Option` into a plain value:
  `maybe ?? fallback`. If `maybe` is `.Some(v)` the result is `v`; if `.None` it is
  `fallback`.
- Pattern matching, `if ... is`, and `let ... else` from Module 07 all work.
- `.map { move v => ... }` transforms the value inside a `Some` and leaves `None`
  alone. The `move` appears because `map` takes ownership of the payload; Module 09
  explains why. For now you can also use `match`.

An `Option` makes absence explicit in the type. A function returning `Option<u64>` tells
its caller: "I might not have an answer." The caller cannot accidentally use `.None`
as if it were a number.

## 3. Failures: `fails`, `fail`, `?`

A function that can fail lists its error types after the return type:

```blood
@derive(Copy, Eq, Show)
pub enum MathError {
    DivByZero,
    Negative,
}

pub fn safe_div(a: i64, b: i64) -> i64 fails { MathError } {
    if b == 0 {
        fail .DivByZero
    }
    if a < 0 || b < 0 {
        fail .Negative
    }
    a / b
}
```

- `fails { MathError }` means "this function may fail with a `MathError`".
- `fail .DivByZero` raises that failure and stops the function immediately.
- The dot shorthand `.DivByZero` works because the function's `fails` row names exactly
  one error type; with several error types, qualify it: `fail MathError.DivByZero`.
- A function with no `fails` clause cannot fail (except by trapping, which you should
  avoid for expected errors).

### Propagating with `?`

If the caller also declares the failure, `?` passes it along:

```blood
pub fn quarter(n: i64) -> i64 fails { MathError } {
    let d = safe_div(n, 4)?     // if safe_div fails, return that failure now
    d + 1
}
```

`?` works on `Option` too: inside a function returning `Option<T>`, `opt?` gives the
inner value on `Some`, or returns `.None` immediately.

### Defaulting with `??`

`??` also works on failures: if the left side fails, evaluate the right side instead.

```blood
pub fn safe_div_or(a: i64, b: i64, fallback: i64) -> i64 {
    safe_div(a, b) ?? fallback
}

assert safe_div_or(10, 2, -1) == 5
assert safe_div_or(10, 0, -1) == -1
```

This function does not need a `fails` row because `??` handles the failure completely.

## 4. Handling failures: `try` / `catch`

To react to a failure — print a message, return a different value, convert the error —
use `try { ... } catch { ... }`:

```blood
pub fn describe_division(a: i64, b: i64) -> str {
    let result = try {
        safe_div(a, b)?
    } catch {
        MathError.DivByZero => -1,
        MathError.Negative => -2,
    }
    "result: $result"
}
```

Rules for `catch`:

- **Name the error type in each arm.** For an enum error, write the full variant:
  `MathError.DivByZero`, not `.DivByZero`. For a struct error, destructure it:
  `InvalidScore { value, max }`. Match all arms (or finish with `_ => fallback`).
- The catch arms are expressions; their type must match the type of the `try` block.
- Inside `try`, `?` may be used. A `?` failure is caught by the catch block.
- `try { ... } catch { ... }` is itself an expression, so you can assign it or return it.
- To handle just some errors and re-raise the rest, end with `_ => ?`. To swallow any
  remaining error with a value, end with `_ => fallback`.
- If an error is an enum variant with a payload, bind it: `InvalidScore { value, .. }`
  or `MathError.NotFound(id)`.
- Failures can come from the standard library too: `std.Malformed` (bad text),
  `std.Overflow` (number too big), `std.NotFound`, `std.sys.IoError` (file/OS errors).
  Their fields can be matched: `std.Malformed { at }`, `std.sys.IoError { path, kind }`.

### Example: parsing with errors

```blood
@derive(Copy, Eq, Show)
pub struct InvalidScore {
    value: u64,
    max: u64,
}

pub fn parse_score(text: str) -> u64 fails { InvalidScore, std.Malformed, std.Overflow } {
    let n = std.num.parse_u64(text.trim())?    // propagates Malformed / Overflow
    if n > 100 {
        fail InvalidScore { value: n, max: 100 }
    }
    n
}

pub fn score_or_zero(text: str) -> u64 {
    try {
        parse_score(text)?
    } catch {
        InvalidScore { .. } => 0,
        std.Malformed { .. } => 0,
        std.Overflow {} => 0,
    }
}
```

`std.num.parse_u64` can fail with `std.Malformed` or `std.Overflow`; the `?` forwards
both, and the `fails` row lists all three error types the function can produce. The
compiler checks that every possible failure is handled.

### `Result<T, E>` and `try f()`

There is also a `Result<T, E>` enum (`.Ok(value)` / `.Err(error)`) for storing a success
or failure as an ordinary value. The expression `try f()` runs an `fails`-style call and
gives a `Result<T, E>` instead of propagating. Most everyday Blood code uses `fails` +
`?`/`??`/`catch` directly, so you will not need `Result` often; remember it exists when
you want to collect several outcomes (for example a `Vec<Result<...>>`).

## 5. Failures in `main` and exit codes

A program's `main` can return an exit code as `u8`:

```blood
pub fn main() -> u8 needs { std.sys.Stdio } {
    try {
        std.sys.Stdio.write_out("working\n")?
        0
    } catch {
        std.sys.IoError { .. } => 1,
    }
}
```

If `main` has no `fails` row and a failure escapes, Blood prints `blood failure:` and
exits with code 1. Catching failures to print a helpful message and return a specific
exit code is the usual pattern for command-line programs (you will do this in Module
14 and the projects).

## 6. Cleanup with `defer` and `errdefer`

`defer action` runs `action` when the current block exits — by falling through,
`return`, `break`, `continue`, `?`, or `fail`. Defers run in reverse order (last
declared, first run). `errdefer action` runs only when the block exits with a failure.

They are perfect for closing files, releasing locks, and undoing partial work. The
canonical example:

```blood
fn write_line(path: str, line: str) -> () needs { std.sys.Fs } fails { std.sys.IoError } {
    let fd: std.os.Fd = std.sys.Fs.open(path, std.sys.OpenHow.Truncate)?
    defer std.sys.Fs.close_quiet(move fd)
    std.sys.Fs.write_all(fd, line)?
}
```

`defer` works on normal exits and is skipped only by traps (which abort the process
anyway). You will see it again when we work with files; for now remember the two
keywords and their difference.

## 7. Your exercises

Open [`main.blood`](main.blood). The error types are already defined; implement the
functions.

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `safe_div(a: i64, b: i64) -> i64 fails { MathError }` | Fail `.DivByZero` for `b == 0`, `.Negative` for negative inputs, else divide |
| 2 | `safe_div_or(a, b, fallback) -> i64` | Call `safe_div`, default to `fallback` on failure (`??`) |
| 3 | `first_even(xs: Vec<i64>) -> Option<i64>` | First even number, or `.None` |
| 4 | `parse_positive(text: str) -> Option<u64>` | Parse a positive number; `.None` on bad input, overflow, or zero |
| 5 | `parse_score(text: str) -> u64 fails { InvalidScore, std.Malformed, std.Overflow }` | Parse; fail `InvalidScore` above 100; propagate parser errors with `?` |
| 6 | `score_or_zero(text: str) -> u64` | Call `parse_score`, return 0 for every kind of failure |
| 7 | `validate_age(age: i64) -> u64 fails { InvalidAge }` | Fail unless `0 <= age <= 130`; otherwise `age.to_u64()` |
| 8 | `describe_age(age: i64) -> str` | `"valid <age>"` or `"invalid <age>"` using try/catch |

Run the tests with `./course.sh test 8`.

### Hints

- 1: two `if ... { fail .Variant }` checks, then `a / b`.
- 2: `safe_div(a, b) ?? fallback`.
- 3: loop with `return .Some(x)`; finish with `.None`.
- 4: `let n = try { std.num.parse_u64(text.trim())? } catch { _ => return .None }`, then
  `if n == 0 { .None } else { .Some(n) }`.
- 5: `let n = std.num.parse_u64(text.trim())?` (the `?` forwards `std.Malformed` and
  `std.Overflow`), then `if n > 100 { fail InvalidScore { value: n, max: 100 } }`.
- 6: list all three errors in the catch block and return 0 for each.
- 7: `if age < 0 || age > 130 { fail InvalidAge { age } }`, then `age.to_u64()`.
- 8: put the successful string and the error arm inside one `try { ... } catch { ... }`.
  Remember the catch arm for an enum error is `MathError.DivByZero`-style; for a
  struct error `InvalidAge { age }` binds the field.

## Stretch goals

- Add a `pub fn parse_percent(text: str) -> Result<u64, InvalidScore>`-style function
  using `try parse_score(text)` and match on `.Ok`/`.Err`. (You will need to mention
  the concrete error type of `try`; experiment and read the compiler message.)
- Write `fn first_word_or(s: str, fallback: str) -> str` that returns the first word of
  `s` (use `s.split_once(" ")` or `s.find(" ")`) and `fallback` when there is no space.
- Chain two fallible functions with `?` and handle the combined error in one `catch`.

## Key takeaways

- `Option<T>`: `.Some(x)` / `.None`; use `??`, `match`, `is`, `let ... else`.
- `fails { E1, E2 }` declares possible failures; `fail .Variant` raises one; `?`
  propagates; `??` defaults; `try`/`catch` handles.
- Catch arms must name their error type; cover every error or finish with a fallback.
- Custom errors are ordinary structs or enums (enums for "one of several reasons",
  structs for a fixed set of fields).
- `defer` runs cleanup on all structured exits; `errdefer` only on failure.
