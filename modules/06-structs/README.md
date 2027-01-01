# 06 — Structs and Methods

**Goal:** group related data into your own types and attach behavior to them.
**Time:** ~50 minutes · [← Previous](../05-collections/README.md) · [Course home](../../README.md) · [Next →](../07-enums-and-matching/README.md)

## What you'll learn

- Defining a `struct` with named fields and defaults
- Creating and updating struct values, including `..` update syntax
- Methods: functions whose first parameter is the type
- Constructors such as `Counter.new()`
- Mutating methods with `mut`
- Deriving behavior with `@derive(...)`
- Struct visibility with `pub`

## 1. Defining and constructing structs

A `struct` bundles named fields of fixed types:

```blood
@derive(Copy, Eq, Show)
pub struct Point {
    x: i64,
    y: i64,
}

let p = Point { x: 1, y: 2 }
let q = Point { x: 1, y: 2 }
assert p == q                       // Eq
assert p.x == 1                     // field access
assert "$p" == "Point { x: 1, y: 2 }"   // Show
```

- `Point { x: 1, y: 2 }` constructs a value. All fields must be given unless they have
  defaults.
- `pub struct` makes the type public; `pub` on fields makes them usable outside the
  defining namespace/package. In your own file/namespace you can access fields freely.
- There are no `class`es or constructors in the OO sense; a struct is plain data, and
  functions (including methods) work on it.

### Field defaults

```blood
@derive(Eq, Show)
pub struct Book {
    title: str,
    pages: u64,
    read: bool = false,
}

let b = Book { title: "Dune", pages: 412 }   // read defaults to false
let c = Book { title: "Dune", pages: 412, read: true }  // or set it explicitly
```

### Changing a field

A local struct variable is mutable like any other `let` binding:

```blood
let p = Point { x: 1, y: 2 }
p.x = 10
assert p.x == 10
```

### Struct update syntax

`..old` fills the fields you do not mention from another value:

```blood
let p = Point { x: 10, y: 20 }
let moved_right = Point { x: 11, ..p }   // y comes from p
assert moved_right == Point { x: 11, y: 20 }
```

Shorthand `Point { x, y }` uses local variables with matching names:
`let x = 3; let y = 4; let p = Point { x, y }`.

## 2. Derives: free implementations

Attributes in Blood start with `@`. `@derive(...)` asks the compiler to generate
implementations for your type:

| Derive | Gives you |
|--------|-----------|
| `Copy` | Values are copied bitwise instead of moved; the type must contain only copyable fields (numbers, `bool`, other `Copy` structs/enums — **not `str` or `Vec`**) |
| `Eq` | `==` and `!=` comparisons |
| `Ord` | `<`, `<=`, `>`, `>=`, and sorting |
| `Hash` | Usable as `Map`/`Set` keys |
| `Show` | `"$value"` string interpolation and printing |
| `Default` | A `Type.default()` zero value |

You can combine several: `@derive(Copy, Eq, Ord, Hash, Show)`. A type with a `str`
field cannot derive `Copy`; it can still derive `Eq` and `Show`.

## 3. Methods

A function whose first parameter has type `T` is a **method** on `T` when its name
starts with `T.`:

```blood
@derive(Copy, Eq, Show)
pub struct Point { x: i64, y: i64 }

pub fn Point.translate(p: Point, dx: i64, dy: i64) -> Point {
    Point { x: p.x + dx, y: p.y + dy }
}

pub fn Point.distance_squared(p: Point) -> i64 {
    p.x * p.x + p.y * p.y
}

let p = Point { x: 1, y: 2 }
let q = p.translate(3, 4)        // q == Point { x: 4, y: 6 }
assert q.distance_squared() == 52
```

- `p.translate(3, 4)` is shorthand for `Point.translate(p, 3, 4)` — both forms work.
- The first parameter is always the receiver. Other parameters follow as usual.
- Methods let you write `r.area()` instead of `area(r)`, which reads naturally when you
  chain operations.

### Constructors (associated functions)

A method that does not take the type as its first parameter is an associated function,
called on the type name:

```blood
@derive(Copy, Eq, Show)
pub struct Counter { count: u64 }

pub fn Counter.new() -> Counter {
    Counter { count: 0 }
}

let c = Counter.new()
assert c.count == 0
```

By convention constructors are named `new`, `from_*`, `with_*`, or `open`.

## 4. Mutating methods: `mut`

To let a method modify the value it is called on, put `mut` in front of the first
parameter:

```blood
pub fn Point.move_by(mut p: Point, dx: i64, dy: i64) {
    p.x += dx
    p.y += dy
}

let p = Point { x: 1, y: 2 }
p.move_by(10, 20)          // note: no `mut` needed at a dot call!
assert p == Point { x: 11, y: 22 }
```

- In the declaration: `mut p: Point` means an **exclusive borrow** — the method may
  modify `p` and the caller sees the changes.
- At a **dot call**, the receiver's `mut` is supplied automatically: `p.move_by(...)`.
- For a free function (not a method) taking `mut`, the caller writes `mut` explicitly:
  `bump(mut n)`. You will see this in Module 09.
- A method that only reads its receiver takes it plainly: `fn Point.distance_squared(p: Point)`.

## 5. Visibility and field access

Inside the defining package and namespace, fields are freely readable and writable.
Other packages only see fields marked `pub` (and only if the struct is `pub`). Keep a
field private (`priv` or no `pub`) when outside code must go through methods to keep
an invariant. In this course, everything lives in one package, so `pub` fields are
mostly documentation; the rule becomes important when you publish libraries.

## 6. Struct methods vs free functions

Both are common. Use a method when the first argument is clearly the "subject" of the
operation (`r.area()`, `counter.increment()`). Use a free function when the operation
combines several equal values (`distance(a, b)`) or is a general utility. Blood's
standard library follows this convention throughout.

## 7. Your exercises

Open [`main.blood`](main.blood). The struct definitions are provided; you add the
methods.

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `Point.translate(p, dx, dy) -> Point` | New point shifted by `(dx, dy)` |
| 2 | `Point.distance_squared(p) -> i64` | `x * x + y * y` |
| 3 | `Rect.area(r) -> f64` | `width * height` |
| 4 | `Rect.perimeter(r) -> f64` | `2.0 * (width + height)` |
| 5 | `Rect.is_square(r) -> bool` | `width == height` |
| 6 | `Book.finish(mut b: Book)` | Set `b.read = true` |
| 7 | `Book.summary(b) -> str` | `"<title> (<pages> pages, read|unread)"` |
| 8 | `Counter.new() -> Counter` | A counter at zero |
| 9 | `Counter.increment(mut c: Counter)` | Add one |
| 10 | `Counter.add(mut c: Counter, n: u64)` | Add `n` |

Run them with `./course.sh test 6`.

### Hints

- 1: `Point { x: p.x + dx, y: p.y + dy }`.
- 2: `p.x * p.x + p.y * p.y`.
- 3–5: plain arithmetic on `r.width` and `r.height`.
- 6: `b.read = true`.
- 7: `let status = if b.read { "read" } else { "unread" }`, then
  `"${b.title} (${b.pages} pages, $status)"`.
- 8: `Counter { count: 0 }`.
- 9: `c.count += 1`. 10: `c.count += n`.

## Stretch goals

- Add a `Point.is_origin(p) -> bool` method and a test.
- Add a `Rect.scaled(r, factor: f64) -> Rect` method returning a new rectangle.
- Add a `Book.percentage_read(b, pages_read: u64) -> f64` method.
- Create a `Circle` struct with a `radius` field and an `area` method, and derive
  `Copy, Eq, Show` on it.

## Key takeaways

- `struct` groups named fields; construct with `Type { field: value, ... }`, update with
  `..old`, default missing fields when declared.
- `@derive(Copy, Eq, Ord, Hash, Show, Default)` generates common behavior; types with
  `str`/`Vec` cannot be `Copy`.
- A method is `fn Type.name(receiver: Type, ...)`; call it as `value.name(...)`.
- `mut` in the first parameter allows mutation; dot calls supply it automatically.
- Associated functions like `Type.new()` construct values.

## 7. Next: making choices with your own types

Structs group *all* fields at once. Often a value is one of several shapes — a
`Circle` or a `Rect`; a `Pending` or `Done` order; `Some` value or `None`. That is what
enums are for, and Blood's pattern matching makes them pleasant to use. On to Module 07.
