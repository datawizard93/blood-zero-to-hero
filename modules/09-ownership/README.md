# 09 — Ownership and Borrowing

**Goal:** understand the rule at the heart of Blood: who owns a value, who may read or
change it, and when it is freed.
**Time:** ~75 minutes (take your time — this is the conceptual center of the language) ·
[← Previous](../08-errors-and-options/README.md) · [Course home](../../README.md) ·
[Next →](../10-generics-and-traits/README.md)

## What you'll learn

- Owners: every heap value has exactly one owner, and the owner frees it
- Borrowing: plain parameters are **read borrows**, `mut` parameters are **exclusive
  borrows**, `move` parameters take **ownership**
- Views: borrowed looks at data (`view str`, slices, index expressions)
- `.clone()`: making an independent owned copy
- Why there are **no lifetime annotations** in Blood
- Linear types: values that must be used exactly once
- How to read the ownership errors the compiler gives you

## 1. The problem ownership solves

When a program creates something on the heap — a `str`, a `Vec`, a file handle — that
memory must eventually be freed. Doing it by hand (like C) invites two classic bugs:

- **Use after free:** memory is freed while someone still points at it.
- **Double free:** two places both try to free the same memory.

Garbage-collected languages (Python, Go, Java) solve this with a runtime collector:
objects stay alive as long as anything can reach them, and a background process frees
the rest. That is convenient, but it costs runtime work and memory, and the compiler
cannot prove much about who is allowed to touch what.

Blood solves it at **compile time**. Before your program runs, the compiler proves that
every value has a single owner, that no borrow outlives the value it points to, and
that nobody mutates a value while someone is reading it. If it cannot prove that, your
program does not compile. There is no garbage collector and no hidden reference
counting.

This is the same core idea as Rust, with one big difference for learners: **Blood has
no lifetime annotations**. In Rust you sometimes write `fn longer<'a>(x: &'a str, ...)`
to tell the compiler how long a borrow lives. Blood's compiler figures that out from
where the value came from, so signatures stay clean.

## 2. The rules in plain words

Think of a value as a book:

1. **One owner.** The owner is responsible for freeing the value. Locals are owners;
   a `Vec` owns its elements; a struct owns its fields.
2. **Moving transfers ownership.** After you hand the book to someone else, you no
   longer have it. If your code tries to read it afterward, the compiler stops you
   (`use_after_move`).
3. **Borrowing lets others look or edit without owning.**
   - Many **read borrows** can exist at once. While they do, nobody may change or free
     the value.
   - One **exclusive borrow** (`mut`) can exist at a time. Nobody else may read or
     change the value until it ends.
   - A borrow ends at the borrower's last use, as determined by the compiler.
4. **Copying is explicit.** To keep a value and also give a copy away, call
   `.clone()`. (Small plain-data types marked `@derive(Copy)` — numbers, `bool`,
   structs of those — copy automatically instead of moving.)
5. **Order of operations matters.** Blood lets you write `v.push(v.len())` and similar
   "use it while changing it" patterns only when they are safe; otherwise the compiler
   explains which borrow conflicts.

## 3. Call-site conventions: read, `mut`, `move`

Every function parameter declares how it uses its argument, and **you repeat that
convention at the call site**:

```blood
pub fn length(s: str) -> u64 {          // read borrow (the default)
    s.len()
}

pub fn add_bang(mut s: str) {           // exclusive borrow: may modify
    s.push("!")
}

pub fn take(s: str) -> u64 {            // read borrow again
    s.len()
}
```

```blood
let greeting = "hello"
let n = length(greeting)                // plain argument: read borrow
add_bang(mut greeting)                  // caller writes `mut` explicitly
assert greeting == "hello!"
```

- A plain parameter `x: T` **borrows** the argument for reading. The caller keeps
  ownership, and can use the value again after the call.
- A `mut x: T` parameter **exclusively borrows** it. The caller writes `mut x` and
  sees any changes the function makes afterward.
- A `move x: T` parameter **takes ownership**. The caller writes `move x`, and cannot
  use `x` afterward.

For **methods** called with a dot, the receiver's `mut`/`move` is supplied
automatically:

```blood
let numbers: Vec<u64> = [1, 2, 3]
numbers.push(4)                         // push takes `mut self`; no `mut` at the dot call
numbers.len()                           // read borrow
```

The compiler enforces the convention in both directions. If a function takes a plain
read borrow, you cannot write `f(move x)` or `f(mut x)` — the callee does not need it.
If it takes `move`, you must write `move x`. The error for this is
`convention_mismatch`, and its hint usually says exactly which keyword to add or drop.

### Mutating the caller's data

```blood
pub fn double_all(mut xs: Vec<u64>) {
    for x in mut xs {
        x *= 2
    }
}

let v: Vec<u64> = [1, 2, 3]
double_all(mut v)
assert v == [2, 4, 6]
```

`for x in mut xs` gives you each element as a mutable place, so `x *= 2` edits the
caller's vector in place. Compare the three `for` modes from Module 05:

| Loop | Meaning | After the loop |
|------|---------|----------------|
| `for x in xs` | read borrow of each item | `xs` still yours |
| `for x in mut xs` | exclusive borrow; `x` can be modified | `xs` still yours, changes visible |
| `for x in move xs` | consume `xs`; each `x` is owned | `xs` is gone |

## 4. Views: borrowing without copying

A **view** is a read-only borrowed look at data owned somewhere else. The standard
ones are slices and index results:

```blood
let text = "hello brave world"
let first: view str = text[0..5]        // a view into text's memory
let word = text[0..5]                   // same thing; type viewed from context
assert word == "hello"
```

Views are cheap (no allocation, no copy) and are how Blood passes text and slices
around. But a view is only valid while the original data is alive, and while any view
exists you cannot mutate the original:

```blood
let text = "hello"
let w = text[0..2]
// text.push("!")      // would be rejected while w is still used later
assert w == "he"
```

You rarely annotate `view` explicitly. The important place you *do* write it is when a
function returns a borrow of its input:

```blood
pub fn first_word(s: str) -> view str {
    let end: u64 = try { s.find(" ")? } catch { std.NotFound { .. } => s.len() }
    s[0..end]
}

let text = "hello brave world"
let w = first_word(text)
assert w == "hello"
// `w` borrows from `text`; the compiler ensures `text` stays alive while `w` is used.
```

The compiler tracks **origins** — where a returned view came from — without any
`'a` syntax from you. If a function tries to return a view of a local variable, or of
a parameter that is not marked as returning a borrow, it fails with `view_escapes` or
a related error.

### Views vs owned strings

- A `str` parameter is a **borrowed** view of text the caller owns.
- A `str` returned as a plain `str` is **owned** by the caller.
- A slice `s[a..b]` is a **borrowed view** even though its type is written `str`.
- To turn a view into an owned `str`, call `.clone()` (or `.to_owned()`). To turn a
  `Vec` slice view `[T]` into an owned `Vec<T>`, call `.to_vec()`.

```blood
pub fn shout(s: str) -> str {           // returns an owned string
    std.text.upper(s)                   // upper allocates a new string
}

pub fn append_suffix(s: str, suffix: str) -> str {
    let out = s.clone()                 // independent owned copy
    out.push(suffix)
    out
}
```

After `let loud = shout(original)`, `original` is untouched. After
`let more = append_suffix(original, "!")`, `original` is untouched too.

## 5. Moving into functions

When a function takes `move`, it intends to keep the value, consume it, or return it:

```blood
pub fn take_sum(move xs: Vec<u64>) -> u64 {
    let total: u64 = 0
    for x in move xs {                  // consumes the vector item by item
        total += x
    }
    total
}

let v: Vec<u64> = [1, 2, 3, 4]
let s = take_sum(move v)
// v cannot be used here: it was moved.
```

Why force `move` when a read borrow might do? Because the signature is a promise (and
a guarantee): the caller knows exactly whether the callee can keep the data, the
callee knows it may consume it, and there is no hidden copy. For big vectors, moving is
free — no data is copied, only the ownership is transferred.

### Cloning instead of moving

Sometimes you want to keep the original **and** hand a version to someone else.
`.clone()` makes an independent deep copy:

```blood
pub fn clone_and_push(xs: Vec<u64>, value: u64) -> Vec<u64> {
    let out = xs.clone()       // xs remains the caller's; out is a fresh vector
    out.push(value)
    out
}

let xs: Vec<u64> = [1, 2, 3]
let ys = clone_and_push(xs, 4)
assert xs == [1, 2, 3]
assert ys == [1, 2, 3, 4]
```

Clone deliberately, not reflexively. Cloning every argument defeats the point of
borrowing and costs time and memory. The **clone ladder** is:

1. **Borrow** with `view`, `get_view`, slices, plain parameters — no copy.
2. **Move** into a sink that will keep the value (`Vec.push`, `Map.insert`, a `move`
   parameter) — no copy.
3. **Clone** (`.clone()`, `.to_owned()`, `.to_vec()`) only when you need two
   independent owners.

## 6. Indexing and moving out of containers

Indexing a vector or map gives you a **view** of the element; it does not give you
ownership:

```blood
let names: Vec<str> = ["ada", "grace"]
let first = names[0]              // first is a view; names is still usable
assert first == "ada"

// If you need an owned string:
let owned = names[0].clone()
```

You cannot move a value out of a vector by indexing it (`move_from_index`). To take an
owned element, use the collection's API: `Vec.pop()` (returns the last element, or
fails `std.NotFound` when empty), `Vec.remove(i)` (returns the element, or fails
`std.NotFound` for a bad index), `Vec.take(i)` / `Vec.replace(i, value)`, or replace
the element with a new value. `std.mem.take(mut x)` swaps a local out with a
default value when you need to move out of a borrowed place.

If you need a fresh value in the same name, shadow or reassign it after the move:

```blood
let v: Vec<u64> = [1, 2, 3]
let n = take_sum(move v)
// v is gone here; using it would be use_after_move.
let v: Vec<u64> = [4, 5]   // a new binding with a new value is fine
assert take_sum(move v) == 9
```

## 7. Linear types: used exactly once

Some values represent resources that must not be ignored or duplicated: file
descriptors, tasks, locks, database handles. Blood marks such types `linear`:

```blood
linear struct Ticket { id: u64 }
```

A linear value must be **consumed exactly once** — passed to a `move` parameter, or
destructured, or released. Dropping it unused is a compile error (`linear_not_consumed`);
cloning it is not allowed. You construct and consume linear values with the API the
type provides (for example `Ticket.new()` and a `move` parameter) and often use
`defer` to guarantee cleanup. You will meet linear types in the standard library
(`std.os.Fd`, tasks, `Shared<T>`); the compiler enforces the "use once" rule for you.

## 8. Reading the borrow checker's errors

Blood's diagnostics name the exact conflict and usually tell you the fix. The most
common ones you will meet in this module:

| Error | What happened | Fix |
|-------|---------------|-----|
| `moved_read_param` | A function returns or stores a value that came from a plain (borrowed) parameter | Add `move` to that parameter, or `.clone()` it |
| `use_after_move` | You used a variable after passing it to `move` | Don't use it; or pass a borrow instead; or `.clone()` |
| `live_view` | You tried to mutate a value while a view of it is still in use | Use the view last, or clone it, or restructure so the write comes after |
| `cannot_mutate_immutable_borrow` | A plain parameter or view was mutated | Add `mut` to the parameter (and at call sites) |
| `convention_mismatch` | Call site used `mut`/`move` where the callee takes a read borrow, or vice versa | Match the signature: add or drop the keyword |
| `view_escapes` | Returned a view of a local or non-borrowed parameter | Return an owned value (`.clone()` / build a new one) or borrow a parameter |

When you get one of these, read the whole message: Blood often prints the first
declaration and the conflicting use, plus a `hint:` line.

## 9. Your exercises

Open [`main.blood`](main.blood). Each function's signature already encodes the
ownership convention; your job is to implement the body correctly, and the tests show
how callers pass arguments.

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `loud(mut s: str)` | Append `"!"` to the caller's string |
| 2 | `double_all(mut xs: Vec<u64>)` | Double every number in place |
| 3 | `fill(mut xs: Vec<u64>, value: u64)` | Set every element in place |
| 4 | `first_word(s: str) -> view str` | Return the first word as a borrow (no copy) |
| 5 | `shout(s: str) -> str` | Return an owned upper-cased copy |
| 6 | `append_suffix(s: str, suffix: str) -> str` | Owned copy of `s` with `suffix` appended |
| 7 | `take_sum(move xs: Vec<u64>) -> u64` | Consume the vector and return the sum |
| 8 | `clone_and_push(xs: Vec<u64>, value: u64) -> Vec<u64>` | New vector with `value` added; `xs` unchanged |

Run the tests with `./course.sh test 9`.

### Hints

- 1: `s.push("!")`.
- 2: `for x in mut xs { x *= 2 }`.
- 3: `for i in 0..xs.len() { xs[i] = value }`.
- 4: find the first space with `s.find(" ")`; if missing (catch `std.NotFound`) the
  end is `s.len()`; return `s[0..end]`. The pattern is in the example above.
- 5: `std.text.upper(s)`.
- 6: `let out = s.clone(); out.push(suffix); out`.
- 7: loop `for x in move xs` and accumulate, or use `xs.fold(0) { acc, x => acc + x }`.
- 8: `let out = xs.clone(); out.push(value); out`.

## Stretch goals

- Write `pub fn second_word(s: str) -> Option<view str>` that returns the word after
  the first space, borrowed from `s`. (You may need to find two spaces or use
  `split_once`; think about whether the returned view still points into `s`.)
- Write `pub fn take_last(move xs: Vec<u64>) -> (Vec<u64>, Option<u64>)` that pops the
  last element and returns the rest plus the popped value.
- Try to implement `pub fn bad_return() -> view str { let local = "temporary"; local[0..3] }`
  and read the error. Then make it owned (`-> str`) and see it pass.
- Design a `linear struct Token { id: u64 }` in a scratch file with a `new` function and
  a `consume(move t: Token) -> u64` function; try to forget to consume one and read the
  `linear_not_consumed` error.

## Key takeaways

- Every value has one owner; moving transfers ownership and makes the old place unusable.
- Plain parameters borrow for reading, `mut` borrows exclusively, `move` takes ownership —
  and callers repeat `mut`/`move` at the call site (dot calls handle the receiver).
- Borrows cannot outlive their owner's data, and live views block mutation. Blood
  infers all of this; you never write lifetime annotations.
- `.clone()` creates an independent owned copy; borrow or move first when you can.
- Linear types must be consumed exactly once; `defer`/`errdefer` help with resources.
- Read compiler errors carefully: they name the conflict and the fix.
