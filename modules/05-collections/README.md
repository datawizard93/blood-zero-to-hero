# 05 — Collections: `Vec`, `Map`, `Set`

**Goal:** store and process groups of values with Blood's three everyday collection types.
**Time:** ~60 minutes · [← Previous](../04-strings/README.md) · [Course home](../../README.md) · [Next →](../06-structs/README.md)

## What you'll learn

- `Vec<T>`: a growable list
- `Map<K, V>`: key → value lookup
- `Set<T>`: unique values
- Iterating, transforming, and sorting collections
- Comprehension syntax
- The difference between borrowing, mutating, and consuming a collection

## 1. `Vec<T>`: a growable list

A `Vec` holds zero or more values of one type, in order.

```blood
let nums: Vec<u64> = [3, 1, 4, 1, 5]   // from a literal
let empty: Vec<u64> = []               // empty literal (type annotation helps)
let names = ["Ada", "Grace"]           // element type inferred: Vec<str>
```

Useful methods and operations:

```blood
let v: Vec<u64> = [3, 1, 4]
v.push(1)                 // append: [3, 1, 4, 1]
assert v.len() == 4
assert v.is_empty() == false
assert v.contains(4)
assert v[0] == 3          // indexing; out of range traps (bounds_check)

let first = v.get_view(0)         // Option<view u64>: borrows the element
let maybe = v.get_cloned(99)      // Option<u64>: None if out of range
assert maybe == .None

v.sort()                  // ascending, in place (needs an orderable element type)
v.sort_by { a, b => b.cmp(a) }    // custom order: here descending

let last = v.pop() ?? 0   // removes and returns the end; fails std.NotFound if empty
```

Important details:

- `v[i]` **traps** if `i` is out of bounds. Use `get_view(i)` or `get_cloned(i)` when
  the index might be missing; they return an `Option` (Module 07/08).
- `v.get(i)` (without `_view`/`_cloned`) is the fallible form that fails with
  `std.NotFound`; most of the time `get_view` or `get_cloned` is what you want.
- `.sort()` requires the elements to be orderable (`Ord`), which numbers are and
  structs are if you derive `Ord`.
- `.sort_by { a, b => ... }` takes a closure returning an ordering; Module 11 goes
  deeper on closures.

## 2. Transforming vectors

Blood's `Vec` has the classic higher-order methods built in:

```blood
let nums: Vec<u64> = [1, 2, 3, 4, 5]

let doubled = nums.map { x => x * 2 }          // [2, 4, 6, 8, 10]
let evens = nums.filter { x => x % 2 == 0 }    // [2, 4]
let total = nums.fold(0) { acc, x => acc + x } // 15

assert nums.any { x => x > 4 }                 // true
assert nums.all { x => x > 0 }                 // true
```

- `.map { x => ... }` returns a new `Vec` with the same length.
- `.filter { x => ... }` keeps elements where the body is `true`.
- `.fold(initial) { acc, x => ... }` reduces to a single value.
- `.any` / `.all` test a condition over all elements.
- `.retain { x => ... }` keeps matching elements **in place** and mutates the vector.
- Comprehensions are a concise alternative for map+filter:
  `let squares = [x * x for x in 1..=4]` gives `[1, 4, 9, 16]`.
  You can add a condition: `[x for x in nums if x % 2 == 0]`.

## 3. Walking a vector: borrow, mutate, or consume

`for` can traverse a `Vec` in three modes:

```blood
let nums: Vec<u64> = [1, 2, 3]

let total = 0
for x in nums {            // read borrow: x is a borrowed view
    total += x
}

for x in mut nums {        // exclusive borrow: x is a mutable place
    x *= 10
}
// nums is now [10, 20, 30]

for x in move nums {       // consumes nums: each x is owned
    // after this loop you cannot use nums again
}
```

- `for x in nums` borrows the vector; you can keep using it afterwards. `x` is a view
  of each element, so for a `Vec<str>` you cannot move `x` out; use `x.clone()` when
  you need to own it.
- `for x in mut nums` lets you change elements in place with `x += ...`, `x = ...`.
- `for x in move nums` takes ownership of the vector and each item. After the loop, the
  vector is gone. Use this when you are done with the collection and need owned items.

This is your first real taste of ownership (Module 09 explains the rules). The compiler
will stop you when you use a vector after moving it.

## 4. `Map<K, V>`: key → value

A `Map` stores values under keys. Keys need equality and hashing (`Eq + Hash`), which
`str` and integers have. The map keeps insertion order until you remove a key.

```blood
let ages: Map<str, u64> = Map.new()
ages.insert("Ada", 36)             // returns nothing; replaces an existing key
ages.insert("Grace", 85)
ages.insert("Ada", 37)             // updates Ada

assert ages.len() == 2
assert ages.contains("Ada")
assert ages.get_cloned("Ada") == .Some(37)     // Option<u64>
assert ages.get_view("Ada") is .Some(v) && v == 37
assert ages.lookup("missing") == .None

let a = ages.remove("Ada")          // Option<u64>, removes the entry
assert a == .Some(37)
assert ages.len() == 1
```

- Reading a missing key with `ages["x"]` is not how maps work in Blood — use
  `get_cloned` / `get_view` / `lookup`.
- `get_cloned(k) ?? default` is a common pattern for counters:

```blood
let counts: Map<str, u64> = Map.new()
for word in "a b a".split_whitespace() {
    let old = counts.get_cloned(word) ?? 0
    counts.insert(word.clone(), old + 1)
}
assert counts.get_cloned("a") == .Some(2)
```

- Iterating a map:

```blood
let total = 0
ages.for_each { name, age => total += age }

for name in ages.keys_view() {        // borrowed keys
    // ...
}
```

`for_each` gives you borrowed keys and values. The closures may mutate local variables
such as `total`; they run immediately. (Stored closures are different — Module 11.)

## 5. `Set<T>`: unique values

A `Set` is a collection of unique keys, with fast membership tests.

```blood
let seen: Set<u64> = Set.new()
let added_first = seen.insert(3)     // true: 3 was not present
let added_again = seen.insert(3)     // false: already there

assert seen.contains(3)
assert seen.len() == 1

let from_literal: Set<u64> = [1, 2, 2, 3]   // duplicates collapse
assert from_literal.len() == 3

for x in seen.items_view() { ... }
```

`insert` returning `bool` is handy: it tells you whether a value was new, which is
exactly what de-duplication and duplicate detection need.

`Set` is also `@prelude`, like `Vec`, `Map`, `Option`, `Result`, and `Ordering`, so you
can write `Set<u64>` without `std.` in front.

## 6. Tuples inside collections

Vectors, maps, and sets can hold tuples too:

```blood
let scores: Vec<(str, u64)> = [("Ada", 90), ("Grace", 95)]
scores.sort_by { a, b => b.1.cmp(a.1) }   // sort by score, descending
assert scores[0].0 == "Grace"
```

This is useful for "top N" lists, pairs of values you want to sort together, and
returning two collections from a function.

## 7. Your exercises

Open [`main.blood`](main.blood) and implement the seven functions. Tests are at the
bottom.

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `sum_of(xs: Vec<u64>) -> u64` | Sum every number |
| 2 | `evens(xs: Vec<u64>) -> Vec<u64>` | New vector with only the even numbers, original order |
| 3 | `sorted_desc(move xs: Vec<i64>) -> Vec<i64>` | Sort largest to smallest and return |
| 4 | `count_words(words: Vec<str>) -> Map<str, u64>` | Count occurrences of each word |
| 5 | `total_score(scores: Map<str, u64>) -> u64` | Sum all values in the map |
| 6 | `has_duplicate(xs: Vec<u64>) -> bool` | True if any number repeats |
| 7 | `unique(xs: Vec<u64>) -> Vec<u64>` | Remove duplicates, keeping first occurrences in order |

Run them with `./course.sh test 5`.

### Hints

- 1: `xs.fold(0) { acc, x => acc + x }`.
- 2: `xs.filter { x => x % 2 == 0 }`.
- 3: `xs.sort_by { a, b => b.cmp(a) }` then `xs`. The `move` in the signature means the
  caller hands over the vector, so you may mutate and return it.
- 4: create `let counts: Map<str, u64> = Map.new()`; loop over words; use
  `counts.get_cloned(word) ?? 0`; insert `word.clone()` with the new count.
- 5: `let total = 0; scores.for_each { _name, score => total += score }; total`.
- 6: keep a `Set<u64>`; if `!seen.insert(x)` you found a duplicate — `return true`.
- 7: keep a `Set<u64>` and an output `Vec<u64>`; push `x` to the output only when
  `seen.insert(x)` returns true. This keeps the first occurrence.

## Stretch goals

- Write `most_common(words: Vec<str>) -> Option<str>` using a `Map` and sorting. (You
  will need `Option`; peek at Module 08 or try returning the word directly and handle
  the empty case separately.)
- Write `flatten(grid: Vec<Vec<u64>>) -> Vec<u64>`.
- Write `intersection(a: Set<u64>, b: Set<u64>) -> Vec<u64>` using `contains`.
- Given a `Vec<u64>`, produce a `Vec<(u64, u64)>` of `(index, value)` pairs and sort by
  value descending.

## Key takeaways

- `Vec` is the growable list: `push`, `len`, `sort`, `sort_by`, `map`, `filter`, `fold`,
  `any`, `all`, `retain`, comprehensions.
- `Map` maps keys to values: `insert`, `get_cloned`, `get_view`, `lookup`, `contains`,
  `remove`, `for_each`, `keys_view`.
- `Set` stores unique values; `insert` returns whether the value was new.
- `for x in xs` borrows, `for x in mut xs` mutates, `for x in move xs` consumes.
- `v[i]` traps when out of bounds; use `get_view` / `get_cloned` when absence is normal.
