# 04 — Strings and Text

**Goal:** manipulate text confidently with Blood's string library.
**Time:** ~45 minutes · [← Previous](../03-functions-and-control/README.md) · [Course home](../../README.md) · [Next →](../05-collections/README.md)

## What you'll learn

- String literals, escapes, raw strings, and interpolation
- Building strings with `.push(...)`
- Common methods: `len`, `trim`, `split_whitespace`, `split`, `lines`, `contains`,
  `starts_with`, `ends_with`, `replace`, `find`
- Slicing text and the `view str` idea
- Iterating characters and handling Unicode at a high level

## 1. String literals

```blood
let plain = "hello"
let escaped = "line one\nline two\ttabbed"
let quote = "she said \"hi\""
let raw = r"C:\temp\file.txt"          // raw string: backslashes are literal
let raw2 = r#"he said "hi""#           // raw with # delimiters
```

Escape sequences include `\n` (newline), `\t` (tab), `\\` (backslash), `\"` (double
quote), and `\0` (NUL). A raw string `r"..."` does not process escapes at all.
`r#"..."#` lets you include quotes inside a raw string.

### Interpolation

```blood
let name = "Ada"
let n: u64 = 3
assert "hello $name" == "hello Ada"
assert "next is ${n + 1}" == "next is 4"
assert "$$5" == "$5"                    // $$ is a literal dollar sign
```

- `$name` inserts a variable. The name stops at the first character that cannot be part
  of an identifier, so `"$user.name"` means `user` followed by the literal text `.name`.
- Use `${...}` for anything more complex: `${user.name}`, `${a + b}`, `${items[0]}`.
- The interpolated value must be showable (`Show`); numbers, `bool`, `str` and types
  with `@derive(Show)` all are.

## 2. Building strings with `push`

Blood has no `+` for strings. To build text, start with an empty string and push pieces:

```blood
let out = ""
out.push("hello")
out.push(" ")
out.push("world")
// out == "hello world"
```

`out.push(x)` appends the text `x` (a `str`) in place. `out.push_u64(n)` and
`out.push_i64(n)` append numbers; inside a format string `"$n"` does the same.

```blood
let line = "count="
line.push_u64(42)
assert line == "count=42"
```

## 3. Measuring and inspecting

```blood
let s = "  Hello, Blood  "
assert s.len() == 16
assert s.is_empty() == false
assert "".is_empty()
assert s.contains("Blood")
assert s.starts_with("  He")
assert s.ends_with("  ")
assert s.trim() == "Hello, Blood"
assert "Hello".byte(0) == 'H'        // byte at an index, as u8
```

- `.len()` on a `str` is the number of **bytes** in its UTF-8 encoding, not characters.
  For ASCII text they are the same; Unicode text needs care (see below).
- `.trim()` removes whitespace from both ends and returns the trimmed string.
- `.contains`, `.starts_with`, `.ends_with` return `bool`.

## 4. Splitting and joining

```blood
let parts = "a,b,c".split(",")             // Vec<str>: ["a", "b", "c"]
assert parts.len() == 3
assert parts[1] == "b"

let words = "  one   two\tthree\nfour ".split_whitespace()
// Vec<str> with four words — handles spaces, tabs and newlines

let lines = "first\nsecond\nthird".lines()  // Vec<str>

let joined = std.text.join(parts, "-")      // "a-b-c"
```

- `.split(sep)` splits on an exact separator.
- `.split_whitespace()` is ideal for word counting.
- `.lines()` splits on newlines.
- To read a single value formatted as `"key=value"`, `split_once` returns a pair:
  `let p = "key=value".split_once("=")?; p.before == "key"; p.after == "value"`.
  `split_once` fails with `std.NotFound` when the separator is missing (Module 08
  shows how to handle failure).

## 5. Replacing and searching

```blood
assert "blood is blood".replace("blood", "***") == "*** is ***"

let pos: u64 = try { "hello world".find("world")? } catch { std.NotFound { .. } => 0 }
assert pos == 6
```

`.replace(old, new)` returns a new string with every occurrence replaced. `.find(needle)`
returns the byte index of the first occurrence; it **fails** with `std.NotFound` when
the needle is absent. For now, the `try { ... } catch { ... }` wrapper turns the failure
into a fallback; Module 08 explains what is happening. `.find` is useful for splitting
at a position you control.

## 6. Slicing and views

You can index a string to get a piece of it:

```blood
let text = "hello brave world"
let hello = text[0..5]      // "hello"
let brave = text[6..11]     // "brave"
```

A slice of a `str` is a **view**: it borrows the original text instead of copying it.
That is fast, but it means the slice is only valid while `text` is alive. The compiler
tracks this for you (Module 09 goes deep on ownership). For now, remember two things:

- `s[a..b]` has type `str` (as a borrowed view), and you can pass it to functions that
  take `str`, compare it, etc.
- If you need to **own** a copy (for example to store it in a `Vec<str>` or a struct),
  call `.clone()` on the view: `let owned = text[0..5].clone()`.

`text[0..5]` is in byte indices. Slicing a `str` at an index that cuts a multi-byte
UTF-8 character traps with `utf8_boundary`; for ASCII (and for indices you got from
`.find` or byte scans) this is not an issue. The end of a slice may be omitted:
`s[6..]` and `s[..5]` also work when the compiler knows the shape.

## 7. Characters and Unicode

A `str` is UTF-8 text. If you need to walk it character by character, use `.chars()`:

```blood
let out = ""
for c in "héllo".chars() {
    out.push_char(c)
}
assert out == "héllo"
```

- `c` has type `std.text.Char` (a Unicode scalar value). You can compare it to a
  character literal: `if c == 'a' { ... }`, or range-check it:
  `if c >= 'a' && c <= 'z' { ... }`.
- `out.push_char(c)` appends one character (or use `out.push(std.text.upper(s))` for
  whole-string case changes).
- `std.text.lower(s)` / `std.text.upper(s)` return a new string with case changed.
- `std.text.ascii_lower_str(s)` / `std.text.ascii_upper_str(s)` are ASCII-only variants.
- `.byte(i)` gives the raw byte at index `i` as a `u8`, which is ideal for simple ASCII
  palindromes and scanning.

## 8. Your exercises

Open [`main.blood`](main.blood). The tests are already written.

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `initials(full_name: str) -> str` | First letter of each word, upper-cased: `"Ada Lovelace"` → `"AL"` |
| 2 | `word_count(text: str) -> u64` | Number of whitespace-separated words |
| 3 | `is_palindrome(text: str) -> bool` | True if text reads the same backwards (lowercase ASCII letters/digits input) |
| 4 | `reverse_words(sentence: str) -> str` | Reverse word order: `"the quick fox"` → `"fox quick the"` |
| 5 | `capitalize_words(sentence: str) -> str` | Upper-case the first letter of each word, single spaces between words |
| 6 | `censor(text: str, bad: str) -> str` | Replace every occurrence of `bad` with `"***"` |

Run them with `./course.sh test 4`.

### Hints

- 1: `for word in full_name.split_whitespace()`: skip empty words, take `word[0..1]`,
  upper-case it with `std.text.upper(...)`, push it into an output string.
- 2: `text.split_whitespace().len()`.
- 3: `let n = text.len()`; loop `for i in 0..n / 2`, compare `text.byte(i)` with
  `text.byte(n - 1 - i)`. Return `false` at the first mismatch, `true` after the loop.
- 4: collect `let words = sentence.split_whitespace()`. Build an output string, pushing
  a space before every word except the first. To walk backwards, use
  `for i in 1..=words.len()` and index `words[words.len() - i]`.
- 5: like exercise 1, but push a space between words, then push the upper-cased first
  slice `word[0..1]`, then the rest `word[1..]`.
- 6: `text.replace(bad, "***")`.

## Stretch goals

- Write `count_vowels(s: str) -> u64` using `.chars()` and a match or comparisons.
- Write `strip_prefix(s: str, prefix: str) -> str` that returns the rest when `s` starts
  with `prefix`, otherwise `s` unchanged. (Think about which type the return value should
  have — a view or an owned string? For now `.clone()` when needed.)
- Try slicing `"héllo"` at index 2. If you hit `utf8_boundary`, that is the compiler
  protecting you from cutting a character in half. Use `.chars()` or
  `std.text.is_char_boundary(2)` to work safely.

## Key takeaways

- `"$var"` and `"${expr}"` interpolate; `$$` is a literal dollar; `r"..."` is raw.
- Strings have no `+`; build text with `push`, `push_char`, `push_u64`, or `std.text.join`.
- `split_whitespace`, `trim`, `contains`, `replace`, `find`, `chars` cover most text work.
- Slicing produces a borrowed view; use `.clone()` when you need an owned copy.
- `.len()` counts bytes; iterate `.chars()` for character-aware code.
