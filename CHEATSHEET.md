# Blood Cheatsheet

A one-page reference for everything in this course. Tested with Blood **0.0.29**.
For the full reference, run `blood guide` or `blood guide <topic>`.

## Project and commands

```
package.blood:
Package {
    name: "my_app"
    version: "0.1.0"
    toolchain: "0.0.29"
    entry: "my_app.main"     // default entry for `blood run`
}
```

```sh
blood new hello          # create a package
blood check              # typecheck + ownership, no tests
blood test               # run tests (incremental)
blood test -k NAME       # filter tests by name
blood test --show-output # show dbg/prints
blood test --engine vm   # deterministic VM (tasks, shrinking)
blood run [-- args...]   # build and run entry (or `blood run file.blood -- args`)
blood build [--dev] -o bin
blood lint [--fix]
blood guide std|language|ownership|effects|concurrency|testing|traps|...
blood map --sig 'std.Vec.*'    # inspect signatures
blood show --docs std.sys.Fs   # docs for a symbol
```

No imports. Files declare `namespace a.b`. Dotted paths; no `::`. No semicolons
(optional). Comments: `//` and `///` only (no `/* */`).

## Variables and types

```blood
let count = 0                 // u64; let bindings are MUTABLE already (no `let mut`)
let n: u64 = 5
let small = 5u8
let signed: i64 = -3
let pi = 3.14                 // f64
let ok = true
let text = "hi"
let pair: (u64, str) = (2, "two")
let empty = ()                // unit
const MAX: u64 = 100          // constants are UPPER_SNAKE_CASE
```

Types: `u8 u16 u32 u64`, `i8 i16 i32 i64`, `f32 f64`, `bool`, `str`, `[T]` (slice
view), `[T; N]`, `Vec<T>`, `Option<T>`, `Result<T, E>`, `Map<K, V>`, `Set<T>`,
`Box<T>`, tuples `(A, B)`, `view T`.

No implicit numeric conversions; no `as` cast. Use:
`x.to_u64()`, `x.to_i64()`, `x.to_f64()`, `s.to_owned()`, etc.
Untyped literal error → add suffix (`1u64`) or annotate (`let n: u64 = 1`).

Operators (tightest first): unary `- ! ~`, `* / %`, `+ -`, `<< >>`, `&`, `^`, `|`,
comparisons, `== !=`, `is`, `&&`, `||`, `??` (right-assoc), `=`.

Arithmetic is **checked** (overflow traps). Wrapping: `x.wrapping_add(y)` (also
`wrapping_sub/mul`). Fallible: `x.checked_add(y)` etc. Compound assignment: `+= -= *=
/= %= |= &= ^= <<= >>=`.

## Strings

```blood
let s = "hi $name"            // interpolation; ${expr} for complex holes; $$ = literal $
let raw = r"C:\path"          // raw string; r#"..."# allows quotes
s.len()                       // bytes (u64)
s.is_empty()  s.trim()  s.contains(t)  s.starts_with(t)  s.ends_with(t)
s.split(sep)                  // Vec<str>
s.split_whitespace()          // Vec<str>
s.lines()                     // Vec<str>
s.replace(old, new)           // new str
s.find(needle)                // u64, fails std.NotFound
s[0..n]  s[a..b]  s[a..]      // slices: borrowed views; .clone() to own
s.byte(i)                     // u8 at byte index
s.chars()                     // iterate chars (std.text.Char)
let out = ""; out.push("x"); out.push("$n"); out.push_char(c); out.push_u64(n)
std.text.join(parts, "-")     // join Vec<str>
std.text.upper(s)  std.text.lower(s)
std.text.ascii_upper_str(s)  std.text.ascii_lower_str(s)
```

No `+` on strings. Interpolated values need `Show`.

## Control flow

```blood
if cond { a } else if other { b } else { c }         // expression

while cond { ... }

for i in 0..n { }            // 0 .. n-1
for i in 1..=n { }           // 1 .. n
for x in xs { }              // read borrow
for x in mut xs { x += 1 }   // exclusive borrow, edits in place
for x in move xs { }         // consume
for _ in 0..3 { }

loop (i: u64 = 0, acc: u64 = 0) {
    if i > n { break acc }
    continue(i + 1, acc + i)  // next state: all state vars in order
}

return value                  // early return; a block's last expression is returned
```

## Functions, structs, enums

```blood
pub fn add(a: u64, b: u64) -> u64 { a + b }

@derive(Copy, Eq, Show)       // Copy only if all fields Copy (never with str/Vec)
pub struct Point { pub x: i64, pub y: i64, pub tag: str = "" }

pub fn Point.shift(p: Point, dx: i64) -> Point {   // method if first param is Point
    Point { x: p.x + dx, ..p }                    // ..p: copy remaining fields
}
pub fn Point.move_by(mut p: Point, dx: i64) { p.x += dx }  // mutates caller; dot calls auto-mut

let p = Point { x: 1, y: 2 }
p.move_by(3)                  // no `mut` at dot call
```

```blood
@derive(Copy, Eq, Show)
pub enum Shape { Circle { r: f64 }, Rect { w: f64, h: f64 }, Dot }

match shape {
    .Circle { r } => 3.14159 * r * r,
    .Rect { w, h } => w * h,
    .Dot => 0.0,
}
```

- Match must be **exhaustive**; arms are expressions of one type.
- `..` ignores fields: `.Circle { .. }`.
- Or-pattern: `.Monday | .Tuesday => ...`; wildcard `_`.
- Guard: `x if x > 0 => ...`.
- `if value is .Some(v) { ... }`; `let .Some(v) = opt else { return }`.
- Match tuples: `match (a, b) { (.Some(x), .Some(y)) => ..., _ => ... }`.
- Single-field variants use positional form: `.Some(x)`, `.Ok(v)`, `.Err(e)`.
- No float patterns: compare floats with `==`/`<`.

## Derives

`@derive(Copy, Eq, Ord, Hash, Show, Default, std.Json, cli.Command, ...)`
- `Copy`: bitwise copy (all fields Copy; no `str`, `Vec`).
- `Eq`: `== !=`; `Ord`: `< <= > >=`, `.cmp`, `.sort`; `Hash`: map/set keys.
- `Show`: `"$x"`; `Default`: `T.default()`.
- `Clone` is automatic and structural: never derive or implement it; use `.clone()`.

## Options and failures

```blood
let o: Option<u64> = .Some(3)
o.is_some()  o.is_none()
o ?? 0                              // default on .None
o.map { move v => v + 1 }           // move payload
if o is .Some(v) { ... }

@derive(Copy, Eq, Show)
pub enum MathError { DivByZero, Negative }
@derive(Copy, Eq, Show)
pub struct TooBig { n: u64 }

pub fn checked(n: u64) -> u64 fails { TooBig } {
    if n > 100 { fail TooBig { n } } else { n }
}

pub fn use(x: u64) -> u64 {
    let a = try { checked(x)? } catch { TooBig { .. } => 100 }
    a + (checked(x) ?? 100)         // ?? default on failure
}

pub fn two(n: u64) -> u64 fails { MathError } {   // single error type: `.Variant`
    if n == 0 { fail .DivByZero }
    n * 2
}
```

- `?` propagates failure (or `.None` in Option-returning functions); `??` defaults.
- `catch` arms **name the error type**: `MathError.DivByZero`, `TooBig { n }`,
  `std.Malformed { .. }`, `std.Overflow {}`; end with `_ => ?` or `_ => fallback` if
  not exhaustive.
- `try f()` yields `Result<T, E>`; `try { ... } catch { ... }` handles.
- Error values: `std.Malformed { at }`, `std.Overflow {}`, `std.NotFound {}`,
  `std.sys.IoError { path, kind }`, `std.json.Bad { .. }`, `cli.Usage`-style errors.
- `defer action` runs on every structured exit; `errdefer action` only on failure.
- `pub fn main() -> u8` sets the exit code.

## Ownership and borrowing

| Where | Read borrow (default) | Exclusive borrow | Ownership transfer |
|-------|----------------------|------------------|--------------------|
| Parameter | `x: T` | `mut x: T` | `move x: T` |
| Call site (free fn) | `f(x)` | `f(mut x)` | `f(move x)` |
| Dot call | `x.m()` | `x.m()` (auto) | `x.m()` (auto) |
| `for` loop | `for x in xs` | `for x in mut xs` | `for x in move xs` |

- Locals own values; after `f(move x)`, `x` is unusable (`use_after_move`).
- Slices, indexing (`xs[i]`), and plain parameters are **views**; they do not copy.
- Borrow conflict ends at the last use of the view; writes while a view is live fail
  (`live_view`).
- Return owned data from borrowed params with `.clone()`; or return `view str` to lend.
- `.clone()` deep-copies an owner; `.to_owned()` turns a view `str` into owner;
  `.to_vec()` turns a slice view into a `Vec`.
- Convention mismatch (passing `move` where the callee reads) is a compile error: match
  the signature exactly.
- `linear` values must be consumed exactly once (e.g. tasks, file descriptors).

## Closures, generics, traits

```blood
xs.map { x => x * 2 }
xs.filter { x => x > 0 }
xs.fold(0) { acc, x => acc + x }
xs.any { x => x > 5 }   xs.all { x => x > 0 }
xs.sort_by { a, b => b.cmp(a) }         // Ordering: .Less .Equal .Greater
xs.retain { x => x % 2 == 0 }           // in place
xs.for_each { x => ... }
m.for_each { k, v => ... }

fn apply(x: u64, f: u64 -> u64) -> u64 { f(x) }
let stored: fn(u64) -> u64 = { x => x * 2 }   // stored: non-capturing, pure, no fails
```

Closure types: `A -> B`, `(A, B) -> R`, `() -> R`, `(mut T) -> R`, optional `fails E`.
Inline capturing closures must be passed straight into a call (not stored).

```blood
pub fn largest<T: std.Ord + std.Clone>(xs: Vec<T>) -> Option<T> { ... }

pub trait Scored {
    fn points(me: Self) -> u64;
    fn grade(me: Self) -> str { if me.points() >= 90 { "A" } else { "F" } }
}
impl Scored for Quiz {
    fn points(me: Self) -> u64 { me.correct * 10 }
}
pub fn report<T: Scored>(x: T) -> str { "${x.points()} (${x.grade()})" }
```

Bounds: `std.Copy`, `std.Clone`, `std.Eq`, `std.Ord`, `std.Hash`, `std.Show`,
`std.Default`. No `dyn` trait objects (use enums, generics, or services).

## Collections

```blood
let v: Vec<u64> = [1, 2, 3]
v.push(4)  v.len()  v.is_empty()  v.contains(2)
v.pop()                  // last element; fails std.NotFound if empty
v[0]                     // view; traps if out of range
v.get_view(0)            // Option<view T>
v.get_cloned(0)          // Option<T>
v.sort()  v.sort_by { a, b => ... }
v.map { x => ... }  v.filter { x => ... }  v.fold(0) { a, x => ... }
v.any { ... }  v.all { ... }  v.retain { ... }
let squares = [x * x for x in 1..=4]

let m: Map<str, u64> = Map.new()
m.insert("a", 1)         // replaces existing key
m.get_cloned("a")        // Option<u64>
m.get_view("a")          // Option<view u64>
m.lookup("z")            // Option<u64>
m.contains("a")  m.len()  m.remove("a")   // remove -> Option<V>
m.for_each { k, v => ... }; m.keys_view()

let s: Set<u64> = Set.new()
s.insert(3)              // true if newly inserted, false if already present
s.contains(3)  s.len()  s.remove(3)  s.items_view()
let from_lit: Set<u64> = [1, 2, 2, 3]    // {1,2,3}
```

Useful extra: `std.num.parse_u64(text)?` → `u64` fails `std.Malformed, std.Overflow`;
`std.num.min(a, b)`, `std.num.max`, `std.num.clamp(x, lo, hi)`.

## Tests

```blood
test "name distinct from functions" {
    assert expr == expected
    assert ok
}

test "seeded" (seed: u64) { assert seed < 8 }       // runs seeds 0..7

test "property" (seed: u64, mut t: std.Tape) {
    let n = t.pick(10)             // 0..10
    let x = t.draw<u64>()          // random u64
    assert ...
}
```

- `dbg(expr)` prints to stderr and returns the value.
- Attributes: `@tag("slow")`, `@skip("why")`, `@timeout(ms: 500)`.
- Tests may use `?` and `provide { ... }` even with no `fails` row.
- Refinement: `type Percent = u64 where self <= 100`; `Percent.check(n) -> Option<Percent>`;
  `Percent(n)` traps if out of range; literals checked at compile time.
- Contracts: `fn f(x: i64) -> i64 requires x > 0 ensures { r => r >= 0 } { ... }`
  (runtime traps `requires_violation` / `ensures_violation`; free functions only).

## Effects and services

```blood
fn read(path: str) -> str needs { std.sys.Fs } fails { std.sys.IoError, std.Malformed } {
    std.sys.Fs.read_text(path)?
}

test "uses fake fs" {
    provide { std.sys.MemFs } {
        std.sys.write_text("/a.txt", "hi")?
        assert read("/a.txt")? == "hi"
    }
}
```

- `needs { Service }`: effect; `fails { Error }`: possible failure.
- Roots (tests, `main`) choose layers with `provide { Layer } { ... }`.
- Standard layers: `std.sys.Clock.{Live,Fixed,Test}`,
  `std.sys.Fs` / `std.sys.MemFs`, `std.sys.Env` / `std.sys.Env.Test`,
  `std.sys.Stdio` / `std.sys.Stdio.Capture` / `.Null`, `std.tasks.Tasks.Deterministic` /
  `PoolTasks`.
- `Clock.Test.advance(std.time.millis(250))`, `.reading()`.
- `std.sys.Stdio.Capture.stdout_text()?`, `.feed_text("...")`.

Custom services:

```blood
pub service Greeter default Greeter.Quiet {
    fn greet(name: str) -> str;
}
pub layer Greeter.Quiet: Greeter {
    fn greet(name: str) -> str { "hello, $name" }
}
pub fn welcome(name: str) -> str needs { Greeter } { Greeter.greet(name) }
```

## Files, CLI, JSON

```blood
std.sys.write_text(path, text)?             // needs Fs, fails IoError
std.sys.Fs.read_text(path)?                 // fails IoError, Malformed
std.sys.Fs.exists(path)?                    // bool, fails IoError
std.sys.Fs.read(path)?                      // Vec<u8>
std.sys.Fs.write(path, bytes)?

@derive(cli.Command)
pub struct Args {
    @cli.Command(short: "n", default: "1", help: "...") times: u64,
    @cli.Command(help: "...") verbose: bool,             // bool = flag
    @cli.Command(positional: true, help: "...") path: str,
}
// or enum Command { Add { ... }, List, Summary } for subcommands
let args = cli.parse<Args>(std.os.args())?    // os.args()[0] is first user arg
// catch parse errors: catch { e => return cli.report(e) }

@derive(std.Json, Eq, Show)
struct Todo { id: u64, title: str, done: bool = false }
let text = std.json.encode(value)              // str
let value = std.json.decode<Todo>(text)?        // fails std.json.Bad
// unit enum variant <-> "Name"; payload variant <-> {"Variant":{"field":...}}
// field attrs: @std.Json(rename: "x"), @std.Json(omit_empty: true)
```

## Concurrency

```blood
pub fn work(a: u64, b: u64) -> u64 needs { std.tasks.Tasks } {
    let (x, y) = all { a * a, b * 2 }
    x + y
}

std.tasks.par_map(xs, { x => x * 2 })          // ordered Vec<U>
scope {
    let t = fork { a + b }
    t.join_ok()                                 // task is linear: join/cancel
}
race_ok {                                       // first success; cancels rest
    { fail FetchError { code: 1 } },
    { 42 },
}
```

Tests: `provide { std.tasks.Tasks.Deterministic } { ... }`.
`main`: `provide { std.tasks.PoolTasks } { ... }` around task-using calls.
`with_timeout(d) { ... }` fails `std.tasks.Timeout`.

## Idioms

- `let` mutable; `mut` only on parameters/call sites.
- One statement per line; `{}` is unit.
- `Name` UpperCamel for types/traits/services; `snake_case` for functions/vars.
- Pattern-match enums exhaustively; add `_` only when truly needed.
- `??` for defaults, `?` for propagation, `catch` when you must react.
- Borrow before clone; move when done; clone only for a second owner.
- Pure core functions + effects at the edges (main) + fakes in tests.
