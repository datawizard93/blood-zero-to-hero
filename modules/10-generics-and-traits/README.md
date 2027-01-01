# 10 — Generics, Traits and Derives

**Goal:** write code that works for many types, and define shared behavior with traits.
**Time:** ~60 minutes · [← Previous](../09-ownership/README.md) · [Course home](../../README.md) · [Next →](../11-closures/README.md)

## What you'll learn

- Generic functions like `fn first<T>(xs: Vec<T>) -> Option<T>`
- Trait bounds (`T: std.Ord + std.Clone`) and why they are needed
- Generic structs and enums
- Defining your own traits, implementing them, and overriding default methods
- The derive attributes: `Copy`, `Eq`, `Ord`, `Hash`, `Show`, `Default`
- Using traits as bounds in your own generic functions

## 1. Why generics?

You already use generic types: `Vec<T>`, `Map<K, V>`, `Option<T>`. A `Vec<u64>` and a
`Vec<str>` share the same code; the element type is a parameter. You can do the same
with functions:

```blood
pub fn first<T: std.Clone>(xs: Vec<T>) -> Option<T> {
    xs.get_cloned(0)
}

let a: Vec<u64> = [5, 6];
assert first(a) == .Some(5)
let b: Vec<str> = ["hi"];
assert first(b) == .Some("hi")
```

- `<T: std.Clone>` declares a type parameter `T`, with a **bound**. The bound says
  which operations are allowed on `T` inside the function.
- Callers usually do not write the type argument: the compiler infers `T` from the
  function's arguments. You can write `first<u64>(a)` when you want to be explicit.
- Why `Clone`? `get_cloned(0)` returns an owned `T`; duplicating a `T` requires
  `T: std.Clone`. Without the bound, the compiler rejects `.clone()` on `T`.

### Bounds you will use

| Bound | Allows | Provided by |
|-------|--------|-------------|
| `std.Copy` | Passing `T` around by bitwise copy | `@derive(Copy)` |
| `std.Clone` | `x.clone()` | Automatic for types whose fields are cloneable |
| `std.Eq` | `a == b`, `a != b` | `@derive(Eq)` |
| `std.Ord` | `<`, `<=`, `>`, `>=`, `.cmp(...)`, sorting | `@derive(Ord)` (plus `Eq`) |
| `std.Hash` | Using values as `Map`/`Set` keys | `@derive(Hash)` |
| `std.Show` | Interpolation `"$x"` | `@derive(Show)` |
| `std.Default` | `T.default()` | `@derive(Default)` |

Combine bounds with `+`: `<T: std.Ord + std.Clone>`. `std.Ord` requires equality as
well, so types that derive `Ord` should also derive `Eq`.

A plain `<T>` on a function also requires the type to be discardable (which all normal
values are). If you ever wrap linear resources, write `<T: ?Discard>`; you will not
need that for most application code.

## 2. Writing a generic function

```blood
pub fn largest<T: std.Ord + std.Clone>(xs: Vec<T>) -> Option<T> {
    if xs.is_empty() {
        return .None
    }
    let best = xs[0].clone()
    for i in 1..xs.len() {
        if xs[i] > best {
            best = xs[i].clone()
        }
    }
    .Some(best)
}
```

Why both bounds?

- `std.Ord` lets us compare `xs[i] > best`.
- `std.Clone` lets us own `best` (`xs[0]` is only a view, so we clone it).

Generic code is checked **once** against its bounds. Inside `largest`, the compiler
knows nothing about `T` except that it is `Ord + Clone`; that is all the function is
allowed to rely on.

## 3. Generic data types

Structs and enums can have type parameters:

```blood
@derive(Eq, Show)
pub struct Pair<A, B> {
    first: A,
    second: B,
}

let p = Pair { first: 1u64, second: "one" }
let q = Pair { first: 1u64, second: "one" }
let r = Pair { first: 2u64, second: "two" }
assert p == q
assert p != r
assert "$p" == "Pair { first: 1, second: one }"
```

`@derive(Eq, Show)` on a generic type generates an implementation for every
instantiation whose type arguments support `Eq` / `Show` (so `Pair<u64, str>` works;
`Pair<SomeNonComparableType, _>` would not implement `Eq`). Generic structs are how
`Vec`, `Map`, and `Option` are built.

### Swapping a pair

```blood
pub fn swap_pair<A, B>(move pair: (A, B)) -> (B, A) {
    let (a, b) = pair
    (b, a)
}

assert swap_pair((1u64, "one")) == ("one", 1)
```

This works for **any** two types. Note `move pair`: taking the tuple by value lets us
destructure it and return the pieces without requiring `Copy` or `Clone`.

## 4. Traits: shared behavior

A **trait** names a set of methods that a type can implement. It is similar to an
interface in Go or an abstract class in Python, but checked at compile time with no
runtime lookup.

```blood
pub trait Scored {
    /// The numeric score.
    fn points(me: Self) -> u64;

    /// Letter grade; this default can be overridden.
    fn grade(me: Self) -> str {
        let p = me.points()
        if p >= 90 {
            "A"
        } else if p >= 80 {
            "B"
        } else if p >= 70 {
            "C"
        } else {
            "F"
        }
    }
}
```

- `Self` means "the type implementing this trait".
- `points` has no body: every `impl` must provide it.
- `grade` has a **default body**: an `impl` may override it or accept the default.
- Trait methods that take `me: Self` are called with dot syntax:
  `x.points()`, `x.grade()`.

### Implementing a trait

```blood
@derive(Copy)
pub struct Quiz { correct: u64 }

@derive(Copy)
pub struct Exam { correct: u64, bonus: u64 }

impl Scored for Quiz {
    fn points(me: Self) -> u64 {
        me.correct * 10
    }
}

impl Scored for Exam {
    fn points(me: Self) -> u64 {
        me.correct * 5 + me.bonus
    }

    // Override the default grade.
    fn grade(me: Self) -> str {
        if me.points() >= 90 { "A" } else { "B" }
    }
}
```

- The method signatures in the `impl` must match the trait's exactly (minus default
  parameter values; there are none here).
- Inside an `impl` method, call other trait methods on `me` (`me.points()`).
- Traits and `impl` blocks are **pure**: they cannot declare `needs` effects. (You can
  put `fails` on a trait method if every implementation agrees; for capability-bearing
  operations Blood uses services, Module 13.)

### Using a trait as a bound

```blood
pub fn report<T: Scored>(x: T) -> str {
    "${x.points()} points (${x.grade()})"
}

let quiz = Quiz { correct: 9 }
assert report(quiz) == "90 points (A)"
assert report(Exam { correct: 10, bonus: 45 }) == "95 points (A)"
```

Inside `report`, `x` can be anything that implements `Scored`, and the compiler
monomorphizes the function for each concrete type — no dynamic dispatch, no boxing.

`T` is passed by value (read-borrow parameter convention applies to the parameter
`x`), so `report` borrows `x`; if you had `move x` you could store it in a `Vec<T>`.
Traits work with generic containers too:

```blood
pub fn total_points<T: Scored>(xs: Vec<T>) -> u64 {
    let total: u64 = 0
    for x in xs {
        total += x.points()
    }
    total
}
```

### Traits in the standard library

Many Blood operations are trait-based: `==` uses `std.Eq`, comparisons and `.sort()`
use `std.Ord`, `"$x"` uses `std.Show`, `Map` keys need `std.Hash` + `std.Eq`. Deriving
those traits is how your own types opt in to the same conveniences as numbers and strings.

There is no `dyn Trait` / trait-object syntax yet; when you need a value that may be
one of several implementations at runtime, use an enum (with `match`), a generic type
parameter, or a service (Module 13).

## 5. Derives you have not met yet

```blood
@derive(Copy, Eq, Ord, Hash, Show)
pub struct Version {
    major: u64,
    minor: u64,
}
```

- `Ord` compares fields in declaration order (and enum variants in declaration order).
  This makes `Vec<Version>.sort()` work and lets you use `<`/`>`.
- `Hash` lets `Version` be a `Map` key or `Set` element.
- `Default` gives `Version.default()` (and `Settings.default()`):

```blood
@derive(Default, Copy, Eq, Show)
pub struct Settings {
    retries: u64,
    port: u16,
    verbose: bool,
}

let s = Settings.default()
assert s.retries == 0 && s.port == 0 && !s.verbose
```

- `Copy` is structural: it requires all fields to be `Copy`. A struct with a `str`,
  `Vec`, or a type that is only `Clone` cannot derive `Copy`; it will be moved instead
  (and can still `.clone()` because `Clone` is automatic for non-linear types with
  cloneable fields — you never write `@derive(Clone)` and the compiler rejects it if
  you try).

## 6. Your exercises

Open [`main.blood`](main.blood). The trait and types are provided; implement the
generic functions and `impl`s.

| # | What to implement | Details |
|---|-------------------|---------|
| 1 | `largest<T: std.Ord + std.Clone>(xs: Vec<T>) -> Option<T>` | Largest item, `.None` if empty |
| 2 | `first<T: std.Clone>(xs: Vec<T>) -> Option<T>` | First item, `.None` if empty |
| 3 | `impl Scored for Quiz` | `points = correct * 10` |
| 4 | `impl Scored for Exam` | `points = correct * 5 + bonus`; override `grade`: `"A"` if `points() >= 90`, else `"B"` |
| 5 | `report<T: Scored>(x: T) -> str` | `"<points> points (<grade>)"` |
| 6 | `total_points<T: Scored>(xs: Vec<T>) -> u64` | Sum of `points()` |
| 7 | `sorted_versions(move vs: Vec<Version>) -> Vec<Version>` | Sort ascending and return |

The `Version`, `Pair`, and `Settings` types, and `swap_pair`, are given complete so
you can see the patterns; their tests pass already.

Run the tests with `./course.sh test 10`.

### Hints

- 1: copy the `largest` implementation from section 2. Start `best = xs[0].clone()`, loop `1..xs.len()`, update
  `best = xs[i].clone()` when `xs[i] > best`.
- 2: `xs.get_cloned(0)`.
- 3–4: multiply/add the fields as described. In `Exam.grade`, use
  `if me.points() >= 90 { "A" } else { "B" }`.
- 5: use the format string in the table; `x.points()` and `x.grade()` work because
  `T: Scored`.
- 6: loop over `xs`, add `x.points()` to a running total.
- 7: `versions.sort()` then `versions`.

## Stretch goals

- Add a `trait Area { fn area(me: Self) -> f64; }` and implement it for a `Circle` and
  a `Rect` struct; write `fn total_area<T: Area>(shapes: Vec<T>) -> f64`.
- Write `pub fn min_and_max<T: std.Ord + std.Clone>(xs: Vec<T>) -> Option<(T, T)>`
  returning the smallest and largest values.
- Define `@derive(Default)` on a struct with a `Vec<u64>` field and check what
  `.default()` produces.

## Key takeaways

- Generics let one function or type work for many element types; bounds declare what
  operations are allowed (`T: std.Ord + std.Clone`).
- Traits name shared behavior; `impl Trait for Type` supplies it; default methods
  reduce duplication; generic functions use traits as bounds.
- `@derive(Copy, Eq, Ord, Hash, Show, Default)` generates standard behavior; `Copy`
  only for plain bitwise-copyable fields, never for `str`/`Vec` owners.
- There are no trait objects (`dyn`); choose enums, generics, or services instead.
