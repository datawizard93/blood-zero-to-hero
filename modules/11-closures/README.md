# 11 — Closures and Higher-Order Functions

**Goal:** pass behavior around as values and write concise collection pipelines.
**Time:** ~45 minutes · [← Previous](../10-generics-and-traits/README.md) · [Course home](../../README.md) · [Next →](../12-testing-and-verification/README.md)

## What you'll learn

- Closure literals `{ x => ... }` and how they capture surrounding variables
- Passing closures to functions with arrow types (`u64 -> bool`, `(A, B) -> R`)
- Trailing-closure syntax with `map`, `filter`, `fold`, `any`, `all`, `sort_by`
- Stored function values with `fn(T) -> R`
- What closures cannot do (capture and be stored, name their own failures)

## 1. What is a closure?

A **closure** is a function you write inline as an expression. It can use variables
from the surrounding code (it "closes over" them).

```blood
let double = 2
let nums: Vec<u64> = [1, 2, 3]
let doubled = nums.map { x => x * double }     // [2, 4, 6]
```

`{ x => x * double }` is a closure that takes one argument `x` and returns `x * double`.
It uses `double` from the outer scope — that is the capturing part.

In Modules 05 and 08 you already called `.map`, `.filter`, `.sort_by`, `.fold` with
braces. Now we look at the machinery.

### Syntax

```blood
{ x => x + 1 }                  // one parameter
{ a, b => a + b }               // two parameters
{ move x => x + 1 }             // take the parameter by ownership (when required)
{ (x: u64) -> u64 => x + 1 }    // explicit parameter and return types
{ => 42 }                       // zero parameters
```

- The body is a normal expression/block. The last expression is returned.
- Parameter types and the return type are usually inferred from where the closure is
  used (the expected function type). Write them when you need clarity or when the
  compiler asks.
- By default closure parameters are read borrows. `move x` takes ownership; some
  methods like `Option.map` require it because they hand ownership of the payload to
  the closure.
- Zero-argument closures are written `{ => expr }`. When a call expects a zero-argument
  callback, `retry() { ... }` is also accepted as trailing syntax.

### Capturing

Closures can read surrounding locals and mutate mutable locals:

```blood
let threshold = 10
let count: u64 = 0
let nums: Vec<u64> = [4, 11, 7, 20]
nums.for_each { x =>
    if x > threshold {
        count += 1
    }
}
assert count == 2
```

(Here `for_each` is a method you can write yourself with a callback parameter; the
standard `Vec` methods like `filter` return a new vector instead of mutating a counter.)

`for` loops are clearer when you only need a count; closures shine when a function
wants to take behavior as a parameter.

## 2. Function types

A function that accepts a closure describes it with an **arrow type**:

| Type | Meaning |
|------|---------|
| `A -> B` | a closure taking one `A` (read borrow) and returning `B` |
| `(A, B) -> R` | two parameters |
| `() -> R` | zero parameters |
| `(mut T) -> R` | takes its argument as an exclusive borrow |
| `A -> B fails E` | may fail with `E` |
| `A -> B from { x }` | borrows from `x` (rare; needed for some generic callbacks) |

Note the difference from a **function pointer**:

- `A -> B` is a closure type. The literal is passed directly into the call, may capture
  locals, and may use the caller's effects/failures.
- `fn(A) -> B` is a stored function value. It can only hold functions/closures that
  capture nothing, have no effects (`needs`), and name no failures. You can store them
  in variables, struct fields, and collections.

```blood
pub fn apply_n(x: u64, n: u64, f: u64 -> u64) -> u64 {
    let current = x
    for _ in 0..n {
        current = f(current)
    }
    current
}

assert apply_n(2, 3, { x => x + 1 }) == 5
```

Inside `apply_n`, `f` is called like any function: `f(current)`.

### Passing a named function

A named function (without `needs`/`fails`) can be passed where a closure is expected:

```blood
fn triple(x: u64) -> u64 { x * 3 }

assert apply_n(1, 2, triple) == 9
```

## 3. Writing higher-order functions

A function is **higher-order** if it takes or returns a function. Here is a `map`
you could have written yourself:

```blood
pub fn map_vec(xs: Vec<u64>, f: u64 -> u64) -> Vec<u64> {
    let out: Vec<u64> = []
    for x in xs {
        out.push(f(x))
    }
    out
}
```

When the standard `xs.map { x => ... }` is used, the closure is written after the
call as a **trailing closure** — no parentheses needed around it. Both spellings work
for normal arguments; trailing is idiomatic when the callback is the last parameter:

```blood
let doubled = xs.map { x => x * 2 }
let kept = xs.filter { x => x > 10 }
let sum = xs.fold(0) { acc, x => acc + x }
names.sort_by { a, b => a.cmp(b) }
```

If a closure is not the last argument, or you are inside an `if`/`while`/`for`/`match`
header, use parentheses: `if xs.any({ x => x > 0 }) { ... }`.

## 4. Closures in practice: `sort_by`

`sort_by` takes a closure `(T, T) -> Ordering`. `Ordering` is an enum with `.Less`,
`.Equal`, `.Greater`; `.cmp(other)` produces one.

```blood
let words: Vec<str> = ["pear", "fig", "apple", "kiwi"]
words.sort_by { a, b => a.len().cmp(b.len()) }
```

For ties you often want a second criterion:

```blood
words.sort_by { a, b =>
    match a.len().cmp(b.len()) {
        .Equal => a.cmp(b),      // same length: alphabetical
        other => other,
    }
}
```

Notice the match arms return `.Equal`/`.Less`/`.Greater` — an `Ordering` value.

## 5. Higher-order functions from the standard library

You have already used most of these on `Vec`: `map`, `filter`, `fold`, `any`, `all`,
`retain`, `sort_by`, `for_each`. Some others worth knowing:

- `xs.find_index { x => ... }` — index of the first match, as an `Option<u64>`.
- `xs.for_each { x => ... }` — run a closure that returns `()` for each item.
- `m.for_each { k, v => ... }` on a `Map`.
- `std.tasks.par_map(items, { x => ... })` (Module 15).

Functions whose callbacks may fail use `fails E` in the closure type; for example
`std.sync.Shared.with_mutex(shared, { mut v => ... })` lets the closure use `fail`/`?`.
Inline closures inherit the enclosing function's `needs` (services) and forward
failures if the callback type declares `fails E`. You do not write `needs`/`fails` on a
closure literal.

## 6. Closures that capture vs stored functions

Blood draws a sharp line:

- **Inline closures** (passed straight into a call) can capture locals freely. They
  cannot be stored in a variable, struct, or returned.
- **Stored function values** have type `fn(A) -> B`. They can only hold named
  functions or non-capturing closures, with no `needs` and no `fails`:

```blood
let double: fn(u64) -> u64 = { x => x * 2 }
assert double(21) == 42
```

Try to store a capturing closure (`{ x => x + threshold }`) and the compiler will tell
you it is unsupported (`second_class_closure`). If you need to pass configuration plus
behavior around, pass the values as arguments or use a struct with data and a generic
function — or a service (Module 13).

Similarly, a closure literal cannot name its own `fails` set; failures come from the
callback type it is passed to or from the enclosing function.

## 7. Your exercises

Open [`main.blood`](main.blood) and implement the seven functions. Tests are at the
bottom.

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `apply_n(x: u64, n: u64, f: u64 -> u64) -> u64` | Apply `f` to `x` exactly `n` times |
| 2 | `keep_matching(xs: Vec<u64>, predicate: u64 -> bool) -> Vec<u64>` | Keep numbers where `predicate(x)` is true, in order |
| 3 | `count_if(xs: Vec<u64>, predicate: u64 -> bool) -> u64` | Count matching numbers |
| 4 | `map_twice(xs: Vec<u64>, f: u64 -> u64) -> Vec<u64>` | New vector with `f(f(x))` for each `x` |
| 5 | `find_first(xs: Vec<u64>, predicate: u64 -> bool) -> Option<u64>` | First matching number, or `.None` |
| 6 | `sort_words_by_length(mut words: Vec<str>)` | Sort by length, ties alphabetically |
| 7 | `total_with_discount(prices: Vec<u64>, discount: u64 -> u64) -> u64` | Sum `discount(price)` for every price |

Run them with `./course.sh test 11`.

### Hints

- 1: `let current = x`; `for _ in 0..n { current = f(current) }`; return `current`.
- 2: make an empty output `Vec`, loop, `if predicate(x) { out.push(x) }`.
- 3: like exercise 2, but increment a counter instead of pushing.
- 4: `xs.map { x => f(f(x)) }`.
- 5: loop and `return .Some(x)` on the first match; `.None` after the loop.
- 6: `words.sort_by { a, b => match a.len().cmp(b.len()) { .Equal => a.cmp(b), other => other } }`.
- 7: `prices.fold(0) { acc, price => acc + discount(price) }`.

## Stretch goals

- Write `pub fn any_above(xs: Vec<u64>, limit: u64) -> bool` with a closure.
- Write `pub fn compose(f: u64 -> u64, g: u64 -> u64, x: u64) -> u64` returning `g(f(x))`.
  (Returning a new closure that captures `f`/`g` is not supported; pass the value in.)
- Write `pub fn sort_by_score(mut rows: Vec<(str, u64)>)` sorting by score descending,
  then name ascending.
- Try to store a capturing closure in a `fn(u64) -> u64` variable and read the error.
  Then rewrite the code passing the captured value as a parameter.

## Key takeaways

- Closures are inline functions `{ x => body }` that capture surrounding locals; the
  trailing form is used with `map`, `filter`, `fold`, `sort_by`, `for_each`, ...
- Callback types are arrow types: `A -> B`, `(A, B) -> R`, `() -> R`, `(mut T) -> R`,
  optionally `fails E`.
- Higher-order functions take closures as parameters and call them inside.
- Only non-capturing, effect-free functions can be stored in `fn(A) -> B` values;
  capturing closures go straight into a call.
- Inline closures inherit the enclosing `needs` and forward declared `fails`.
