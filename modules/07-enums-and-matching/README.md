# 07 — Enums and Pattern Matching

**Goal:** model "one of several things" with enums and take them apart safely with `match`.
**Time:** ~55 minutes · [← Previous](../06-structs/README.md) · [Course home](../../README.md) · [Next →](../08-errors-and-options/README.md)

## What you'll learn

- Enum variants: unit, tuple-style, and named-field
- `match` as an exhaustive expression
- Binding data out of variants, ignoring fields with `..`
- `is` checks, or-patterns, guards, and `let ... else`
- Matching tuples
- `Option` as the enum you have already been using

## 1. Why enums?

A struct says "a value has all of these fields". An enum says "a value is exactly one
of these cases". For example, a shape is either a circle with a radius, a rectangle
with width and height, or a triangle with base and height — never all at once. Encoding
that with an enum means impossible states cannot be constructed.

```blood
@derive(Copy, Eq, Show)
pub enum Shape {
    Circle { r: f64 },
    Rect { w: f64, h: f64 },
    Triangle { base: f64, height: f64 },
}

let c = Shape.Circle { r: 2.0 }
let r = Shape.Rect { w: 3.0, h: 4.0 }
```

Variants can carry data. There are three styles:

```blood
pub enum Example {
    Unit,                                   // no data: .Unit
    Pair(u64, u64),                         // positional fields: .Pair(3, 4)
    Named { width: u64, height: u64 },      // named fields: .Named { width: 3, height: 4 }
}
```

A variant with a single named field uses the positional spelling by convention:
`Option.Some(x)`, `.Ok(value)`, `Error.NotFound(id)`.

## 2. `match`: exhaustive case analysis

`match` compares a value against patterns and runs the first matching arm. It is an
**expression**, so each arm produces a value, and the arms must all have the same type.

```blood
pub fn area(s: Shape) -> f64 {
    match s {
        .Circle { r } => 3.14159 * r * r,
        .Rect { w, h } => w * h,
        .Triangle { base, height } => base * height / 2.0,
    }
}
```

- `.Circle { r }` matches that variant and binds its `r` field to a new local `r`.
- The leading dot is shorthand for the enum name: `.Circle { r }` means
  `Shape.Circle { r }`. You can write `Shape.Circle { r }` if you prefer.
- Every variant must be handled (or covered by a wildcard `_`). If you add a new variant
  later, the compiler shows every `match` that needs updating — this is one of Blood's
  best safety features.

### Ignoring fields with `..`

```blood
pub fn shape_kind(s: Shape) -> str {
    match s {
        .Circle { .. } => "round",
        .Rect { w, h } => if w == h { "square" } else { "rectangle" },
        .Triangle { .. } => "triangle",
    }
}
```

`..` ignores the fields you do not want to name. You only need to bind the fields you
actually use.

### Unit variants and or-patterns

```blood
@derive(Copy, Eq, Show)
pub enum Light { Red, Yellow, Green }

pub fn next_light(light: Light) -> Light {
    match light {
        .Red => .Green,
        .Green => .Yellow,
        .Yellow => .Red,
    }
}

pub fn is_go(light: Light) -> bool {
    match light {
        .Green => true,
        .Red | .Yellow => false,     // or-pattern: one arm for several alternatives
    }
}
```

For a single case, `if` with `is` is shorter:

```blood
if next_light(light) is .Green {
    // ...
}
```

### `_` and guards

`_` matches anything and binds nothing. Guards add a condition to an arm; the guard must
be a pure, read-only expression (no mutation, no function calls with effects):

```blood
match celsius {
    c if c < 0 => "freezing",
    c if c < 20 => "cool",
    c if c < 30 => "warm",
    _ => "hot",
}
```

A match guard can use the values bound in the pattern. Note that guards do not
contribute to exhaustiveness: the compiler still wants a final `_` arm for unusual
values unless every case is covered by patterns/guards provably.

## 3. `if ... is ...` and `let ... else`

`is` tests whether a value matches a pattern and, on success, binds the pattern's
variables for the true branch:

```blood
let maybe: Option<u64> = .Some(7)
if maybe is .Some(v) {
    assert v == 7
} else {
    // v is not in scope here
}

let shape = Shape.Rect { w: 2.0, h: 3.0 }
if shape is .Rect { w, h } {
    assert w * h == 6.0
}
```

`let ... else` is for "unwrap or leave early":

```blood
fn unwrap_or_zero(o: Option<i64>) -> i64 {
    let .Some(v) = o else { return 0 }
    v
}
```

If the pattern fails, the `else` block runs; it must diverge (`return`, `break`,
`continue`, `fail`, or a call to something that never returns).

## 4. Matching tuples

To test several values at once, wrap them in a tuple and match on it:

```blood
pub fn sum_options(a: Option<u64>, b: Option<u64>) -> u64 {
    match (a, b) {
        (.Some(x), .Some(y)) => x + y,
        _ => 0,
    }
}
```

## 5. Making enums useful with derive

Just like structs, enums can derive standard behavior:

```blood
@derive(Copy, Eq, Show)
pub enum Temp { Cold, Mild, Hot }

let t = Temp.Cold
assert t == .Cold
let other: Temp = .Hot
assert t != other
assert "$t" == "Temp.Cold"
```

`@derive(Ord)` orders by variant declaration order (and then by fields), `@derive(Hash)`
lets the enum be a `Map`/`Set` key. An enum can derive `Copy` only if every field of
every variant is copyable. You can also `match` on `str`, as in
`Category.from_str` in the projects.

## 6. `Option`: the enum you have already met

`Option<T>` is just an enum:

```blood
pub enum Option<T> {
    None,
    Some(T),
}
```

So everything in this module applies to it: `match maybe { .Some(v) => ..., .None => ... }`,
`if maybe is .Some(v) { ... }`, and `let .Some(v) = maybe else { ... }`.
Module 08 turns `Option` and error handling into a full toolkit.

## 7. Your exercises

Open [`main.blood`](main.blood). The enum definitions are already there; implement the
matching functions.

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `area(s: Shape) -> f64` | Area of circle, rectangle, or triangle (`3.14159` for pi) |
| 2 | `shape_kind(s: Shape) -> str` | `"round"`, `"square"`, `"rectangle"`, or `"triangle"` |
| 3 | `next_light(light: Light) -> Light` | `Red → Green → Yellow → Red` |
| 4 | `light_action(light: Light) -> str` | `"stop"`, `"slow down"`, or `"go"` |
| 5 | `classify_temp(celsius: i64) -> Temp` | `< 10` → `Cold`, `< 25` → `Mild`, else `Hot` |
| 6 | `temp_advice(t: Temp) -> str` | `Cold → "wear a coat"`, `Mild → "wear a jacket"`, `Hot → "wear a t-shirt"` |
| 7 | `is_weekend(day: Weekday) -> bool` | True for Saturday and Sunday (use an or-pattern) |
| 8 | `next_day(day: Weekday) -> Weekday` | Next day, Sunday wraps to Monday |
| 9 | `sum_options(a: Option<u64>, b: Option<u64>) -> u64` | Sum when both are `Some`, else 0 |
| 10 | `option_or_zero(o: Option<i64>) -> i64` | Unwrap with `let ... else`, or 0 |

Run them with `./course.sh test 7`.

### Hints

- 1: match all three variants; bind `r`, `{ w, h }`, `{ base, height }`.
- 2: use `..` for fields you do not need; in the `Rect` arm use an `if` expression.
- 3–4: list every variant explicitly; no `_` needed.
- 5: plain `if / else if / else` returning `Cold`, `Mild`, or `Hot` (the leading dot
  works because the return type is known).
- 7: `.Saturday | .Sunday => true, _ => false`.
- 8: one arm per day.
- 9: `match (a, b) { (.Some(x), .Some(y)) => x + y, _ => 0 }`.
- 10: `let .Some(v) = o else { return 0 }; v`.

## Stretch goals

- Add a `Shape.is_round(s) -> bool` using `if ... is`.
- Write `first_even(xs: Vec<i64>) -> Option<i64>` — loop, return `.Some(x)` on the first
  even number, and `.None` after the loop. (Notice how natural `Option` feels now.)
- Define an enum `Direction { North, East, South, West }` with a `turn_right` method and
  an `opposite` function.

## Key takeaways

- Enums represent one of several cases, each variant optionally carrying data.
- `match` is exhaustive and an expression; every arm must return the same type.
- `.Variant { field }` binds data; `..` ignores; `|` combines patterns; `_` is wildcard.
- `if value is .Variant(x) { ... }` and `let .Variant(x) = value else { ... }` are
  concise alternatives for two-way checks.
- `Option<T>` is an enum with `.Some(T)` and `.None`; `@derive(Copy, Eq, Ord, Hash, Show)`
  gives enums the same conveniences as structs.
