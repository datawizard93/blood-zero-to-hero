# 12 — Testing, Refinement and Contracts

**Goal:** use Blood's built-in verification tools to catch bugs before and during runtime.
**Time:** ~50 minutes · [← Previous](../11-closures/README.md) · [Course home](../../README.md) · [Next →](../13-effects-and-services/README.md)

## What you'll learn

- Organizing `test` blocks and running them selectively
- Seeded tests: running the same test with many inputs
- Property tests with `std.Tape` (random generation and shrinking)
- Refinement types: `type Percent = u64 where self <= 100`
- Function contracts: `requires` and `ensures`
- What `pkg/verify` adds (model checking and richer property tests)

## 1. Tests, revisited

You have been writing tests since Module 01:

```blood
test "addition is commutative" {
    assert 2u64 + 3 == 3 + 2
}
```

Useful attributes on tests:

```blood
@tag("slow")
@timeout(ms: 500)
@skip("not implemented yet")
test "something expensive" {
    // ...
}
```

Useful `blood test` flags (run `blood test -h` for all):

| Flag | Effect |
|------|--------|
| `-k TEXT` | Only run tests whose name contains `TEXT` |
| `--list` | List matching tests without running |
| `--show-output` | Show `dbg(...)` and program output |
| `--failed` | Rerun only the last failing tests |
| `--release` | Run optimized |
| `--engine vm` | Use the bytecode VM (needed for deterministic task tests and shrinking) |
| `--trace TEST` | VM trace for one test |
| `--seed S` / `--seeds START:COUNT` | Choose seeds for seeded tests |

`dbg(expr)` prints the value and its source location to stderr and returns the value
unchanged. It is stripped from release builds; use it freely while exploring:

```blood
test "debug example" {
    let n = dbg(2u64 + 2)
    assert n == 4
}
```

Run `blood test -k debug --show-output` to see the printed value.

A test may use `?` even though it has no `fails` row: a propagated failure simply marks
the test as failed with that error. Tests may also use `provide { ... }` to swap
services (Module 13).

## 2. Seeded tests

A test with a `seed: u64` parameter runs once per seed (seeds 0 through 7 by default):

```blood
test "seeded sanity" (seed: u64) {
    assert seed < 8
    assert reverse([seed, seed + 1]) == [seed + 1, seed]
}
```

This is how the runner tests a property over several different values. Use
`--seeds 0:100` to try a hundred seeds, or `--seed 3` for a single one.

## 3. Property tests with `std.Tape`

For real random inputs, add `mut t: std.Tape` to the test parameters and draw values
from `t`:

```blood
test "reverse twice gives back the original" (seed: u64, mut t: std.Tape) {
    let n = t.pick(8)                  // 0..=7
    let xs: Vec<u64> = []
    for _ in 0..n {
        xs.push(t.draw<u64>())         // any u64
    }
    assert reverse(reverse(xs.clone())) == xs
}
```

- `t.pick(n)` returns a number in `0..n`.
- `t.draw<T>()` returns a random `T` (for types that support structured random
  generation; `@derive(std.Draw)` adds it to your own types).
- The runner tries several seeds. In the VM engine it can **shrink** a failing assert
  to a smaller counterexample and gives you a `--replay` command to rerun just that
  case. Try changing `reverse` to return `xs` unchanged and run the test to see the
  failure reported.
- No extra package is needed: `std.Tape` is part of `std`.

Write properties as statements that must hold for **all** inputs: invariants
(`reverse(reverse(x)) == x`), relationships (`abs_diff(a, b) == abs_diff(b, a)`),
round trips (`decode(encode(x)) == x`), and bounds (`result >= 0`).

## 4. Refinement types

A refinement type narrows a base type with a predicate:

```blood
pub type Percent = u64 where self <= 100
```

`self` refers to the value being checked. Blood enforces the predicate at two levels:

- **Compile time:** the compiler rejects literals it can see are out of range:
  `let p: Percent = 101` is a type error. It also proves predicates for guarded paths
  (`if n > 100 { 100 } else { n }` returns values the compiler knows are `<= 100`).
- **Runtime:** when a value comes from outside or cannot be proved, construct one with
  a runtime check. `Percent(value)` traps if the predicate fails; the safe spelling is
  `Percent.check(value)`, which returns `Option<Percent>`:

```blood
let ok: Percent = 80                 // fine
assert Percent.check(150).is_none()
let fallback = Percent.check(150) ?? 100u64
```

The compiler checks the predicate on the `??` fallback literal (`100u64` fits) and
returns a `Percent`.

Refinement types turn "is this a valid month / percentage / port?" checks into the
type system. Invalid states become hard to represent, and function signatures document
their preconditions.

## 5. Contracts: `requires` and `ensures`

Free functions can declare runtime contracts:

```blood
pub fn divide(a: i64, b: i64) -> i64 requires b != 0 {
    a / b
}

pub fn abs_value(x: i64) -> i64 ensures { r => r >= 0 } {
    if x < 0 { -x } else { x }
}
```

- `requires condition` is checked when the function is entered; if false, the program
  traps with `requires_violation` (blaming the caller).
- `ensures { r => condition }` is checked when the function returns normally; `r` is
  the return value. If false, it traps with `ensures_violation` (blaming the callee).
  A function that exits with `fail` skips its `ensures` check.
- Conditions must be pure and total `bool` expressions (no effects, no mutations).
- On small concrete functions, the compiler/optimizer can use contracts to remove
  redundant checks and improve code generation. They are **runtime** contracts, not a
  general static proof system: they do not replace tests.

Contracts are also documentation: `requires` says what the caller must guarantee,
`ensures` what the function promises in return.

## 6. What about model checking?

Blood also ships a separate `verify` package (added with `blood pkg add verify --test`)
for deeper property-based testing and finite-state model checking:

```blood
// With the `verify` package added (blood pkg add verify --test):
test "zigzag" {
    verify.property(seed: 494, trials: 200) { mut t =>
        let bits = t.draw<u64>()
        zigzag_decode(zigzag_encode(bits)) == bits
    }
}
```

(Here `zigzag_encode`/`zigzag_decode` are your own functions; the block is an example
of the shape.) `std.Tape` properties above already give you random testing with no
extra dependency.
When you want shrinking across `verify.property`'s helpers, reach for `verify`;
when you want to prove an invariant over **every reachable state** of a finite model
(a lock, a protocol, a small state machine), `verify.spec` explores the state graph
and reports the shortest path to a violation. This is an advanced topic; the official
`docs/guide/testing.md` in the Blood repository is the reference. You will not need
it for this course's exercises.

## 7. Your exercises

Open [`main.blood`](main.blood). The refinement type, functions, contracts, and tests
are there; fill in the function bodies.

| # | Exercise | Details |
|---|----------|---------|
| 1 | `clamp_percent(n: u64) -> Percent` | Clamp into `0..=100` and return as `Percent` |
| 2 | `add_percent(a: Percent, b: Percent) -> Option<Percent>` | `.None` when the sum exceeds 100 |
| 3 | `reverse(xs: Vec<u64>) -> Vec<u64>` | New reversed vector; input unchanged |
| 4 | `abs_diff(a: i64, b: i64) -> u64` | Non-negative absolute difference |
| 5 | `divide(a: i64, b: i64) -> i64 requires b != 0` | Return `a / b` |
| 6 | `abs_value(x: i64) -> i64 ensures { r => r >= 0 }` | Return absolute value |

Run them with `./course.sh test 12`. The property tests for `reverse` and `abs_diff`
run with several seeds; a bug in either will be caught.

### Hints

- 1: `if n > 100 { 100 } else { n }` — the compiler accepts both branches as `Percent`.
- 2: `Percent.check(a + b)`.
- 3: `for i in 1..=xs.len() { out.push(xs[xs.len() - i]) }`.
- 4: `if a >= b { (a - b).to_u64() } else { (b - a).to_u64() }`.
- 5: `a / b`.
- 6: `if x < 0 { -x } else { x }`.

## Stretch goals

- Add a seeded test `(seed: u64, mut t: std.Tape)` that checks `clamp_percent(t.draw<u64>()) <= 100`.
- Define `type Month = u8 where self >= 1 && self <= 12` and write `quarter(m: Month) -> str`
  returning `"Q1"`..`"Q4"`. Use `Month.check` in a test.
- Add an `ensures` clause to your `reverse` function? You cannot express "permutation"
  cheaply, but you can promise `r => r.len() == xs.len()` — try it.
- Run the tests with `blood test --engine vm --seeds 0:20` and compare with native.

## Key takeaways

- `test "name" { assert ... }` is built into the language; `-k`, `--failed`,
  `--show-output`, `--seed`, `--engine vm` and friends control the runner.
- Seeded tests `(seed: u64)` run across seeds; add `mut t: std.Tape` and use
  `t.pick`/`t.draw` for property tests.
- Refinement types (`type T = U where self ...`) enforce invariants at compile time
  where provable and via `.check` / runtime traps otherwise.
- `requires` and `ensures` are runtime contracts on free functions; they document and
  check pre/postconditions but do not replace tests.
- `pkg/verify` offers richer properties and model checking when you need them.
