# 03 — Functions and Control Flow

**Goal:** teach your programs to make decisions and repeat work.
**Time:** ~50 minutes · [← Previous](../02-values-and-types/README.md) · [Course home](../../README.md) · [Next →](../04-strings/README.md)

## What you'll learn

- Defining functions with parameters and return types
- `if`/`else` as an expression
- `while` loops and `for` loops over ranges
- Stateful `loop`s with `continue(...)` and `break value`
- Early `return` and when to use each loop style

## 1. Functions recap

```blood
pub fn max2(a: i64, b: i64) -> i64 {
    if a >= b { a } else { b }
}
```

- Parameters need types. The return type follows `->`.
- A block's last expression is its value. `if a >= b { a } else { b }` is an
  expression, so the whole function body returns its result without `return`.
- All branches of an `if` used as a value must have the same type.
- Use `return value` for an early exit:

```blood
pub fn first_negative(xs: Vec<i64>) -> i64 {
    for x in xs {
        if x < 0 {
            return x
        }
    }
    0
}
```

(We'll cover `Vec` in Module 05; for now read it as "a list of numbers".)

## 2. `if` / `else` as an expression

In Blood, `if` is an expression, not just a statement:

```blood
let label = if score >= 50 { "pass" } else { "fail" }
```

`else if` chains work as you would expect:

```blood
let size = if n < 10 {
    "small"
} else if n < 100 {
    "medium"
} else {
    "large"
}
```

When all you need is a side effect, you can end a branch with a statement; the value
is then `()` (unit).

## 3. Booleans, comparisons, and logic

```blood
let can_vote = age >= 18
let is_teen = age >= 13 && age <= 19
let is_special = age < 3 || age > 90
let not_ready = !ready
```

`&&` binds tighter than `||`, and both short-circuit. Use parentheses if you are ever
unsure: `a && (b || c)`.

## 4. `while` loops

```blood
let i: u64 = 0
let total: u64 = 0
while i < 5 {
    total += i
    i += 1
}
// total == 10
```

Use `while` when you do not know the number of iterations in advance and you have a
simple condition to test each time. Remember `let` is already mutable, so updating `i`
and `total` needs no special syntax.

## 5. `for` loops and ranges

```blood
for i in 0..5 {          // 0, 1, 2, 3, 4  (end excluded)
    // ...
}

for i in 1..=5 {         // 1, 2, 3, 4, 5  (end included)
    // ...
}

for _ in 0..3 {          // `_` ignores the value
    // runs three times
}
```

`for` also walks arrays, slices, `Vec`s, and maps/sets through helper views (Module 05).
`for` may have an `else` branch that runs when the loop finishes without finding
anything, but most of the time an early `return` is clearer.

## 6. Stateful `loop`s

`loop` is for computations that carry state from iteration to iteration. Its header
declares the state, `continue(...)` supplies the next state, and `break value` exits
with a result:

```blood
pub fn sum_to(n: u64) -> u64 {
    loop (i: u64 = 0, acc: u64 = 0) {
        if i > n {
            break acc
        }
        continue(i + 1, acc + i)
    }
}
```

- The header `(i: u64 = 0, acc: u64 = 0)` names and types the state variables. They are
  re-bound fresh on each iteration, so you do not write `i += 1` here.
- `continue(args...)` takes the **new values for all** state variables, in order.
  `continue(i + 1, acc + i)` is the whole update.
- `break acc` leaves the loop and makes the loop expression evaluate to `acc`.
- A `loop` that never breaks (and has no `return`) is rejected by the compiler, because
  it has no result type. If you want an endless loop, use `while true { ... }`.
- Inside a `loop`, you can still use `return`, or `break` with no value only when the
  loop's value is not used.

Which loop should you pick?

| Situation | Use |
|-----------|-----|
| Known range of numbers | `for i in a..b` or `for i in a..=b` |
| Condition changes each step | `while condition { ... }` |
| Carry several values between iterations | `loop (state...) { ... continue(...) }` |
| Search and stop early | any loop with `return` |

## 7. Compound assignment

Blood has `+=`, `-=`, `*=`, `/=`, `%=`, `|=`, `&=`, `^=`, `<<=`, `>>=`:

```blood
let x: u64 = 10
x += 5     // 15
x *= 2     // 30
x /= 4     // 7
x -= 1     // 6
```

They work on local variables and on mutable places (Module 06).

## 8. Your exercises

Open [`main.blood`](main.blood) and implement the six functions; tests are at the bottom.

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `max2(a: i64, b: i64) -> i64` | Larger of two numbers |
| 2 | `sum_to(n: u64) -> u64` | Sum of 0 through n (inclusive) |
| 3 | `factorial(n: u64) -> u64` | n! with `0! == 1` |
| 4 | `collatz_steps(n: u64) -> u64` | Steps to reach 1 under Collatz rules (even → /2, odd → 3x+1) |
| 5 | `fizzbuzz(n: u64) -> str` | Lines 1..n joined by `"\n"`, no trailing newline |
| 6 | `count_multiples(limit: u64, d: u64) -> u64` | How many multiples of d are in 1..=limit; 0 if d == 0 |

Run them with `./course.sh test 3`.

### Hints

- 1: a single `if` expression.
- 2: the `sum_to` example above is the solution — type it yourself and make sure you
  understand each part.
- 3: `let acc: u64 = 1` and `let i: u64 = 2`, `while i <= n { acc *= i; i += 1 }`. For
  n = 0 or 1 the loop does not run and the result is 1.
- 4: `let x = n`, `let steps: u64 = 0`; while `x != 1`: if `x % 2 == 0` set `x /= 2`,
  else `x = 3 * x + 1`; then `steps += 1`. Return `steps`.
- 5: build the output with `let out = ""`; for each `i` push a newline first if
  `i > 1`, then push `"Fizz"`, `"Buzz"`, `"FizzBuzz"`, or `"$i"`. Build carefully:
  multiple of 15 first, then 3, then 5.
- 6: guard `d == 0` with an early `return 0`, then `limit / d` counts the multiples.

## Stretch goals

- Write `gcd(a: u64, b: u64) -> u64` with a `while` loop (Euclid's algorithm) and add a
  test. (You may need a temporary variable: `let t = a; a = b; b = t % b`.)
- Rewrite `factorial` with a `for` loop and compare.
- Write `first_divisor(n: u64) -> u64` that returns the smallest divisor greater than 1,
  or `n` itself when `n` is prime. Use early `return`.

## Key takeaways

- `if` is an expression; the last expression of a function is its return value.
- `while` for conditions, `for i in a..b` / `a..=b` for ranges, `loop (state)` with
  `continue(...)`/`break value` for stateful iteration.
- A `loop` must break (or return) so it has a type.
- Compound assignment operators update variables and mutable places in place.
