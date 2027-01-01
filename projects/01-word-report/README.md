# Project 01 — Word Report

**Goal:** build a real multi-file command-line program that reads a text file and
reports word statistics.
**Time:** ~90 minutes · [Course home](../../README.md) · [Next project →](../02-expense-tracker/README.md)

## What you'll build

A small CLI tool `word-report`:

```sh
blood run -- story.txt
```

```
Total words: 8
Unique words: 5
Top words: the (3), and (2), bat (1)
```

It reads a text file, splits it into words, counts them case-insensitively while
ignoring punctuation, finds the top three words (ties broken alphabetically), and prints
a summary.

You will practise: strings and splitting (Module 04), `Vec`/`Map` and sorting (05),
structs and methods (06), `Option`/failures/`?`/`??`/`catch` (08), ownership (09),
closures and `sort_by` (11), files and effects (13), CLI and tests (12, 14).

## Files

```
projects/01-word-report/
  package.blood       manifest (already set up)
  words.blood         ← YOU edit this: counting, ranking, analysis, formatting
  main.blood          command-line entry point (already complete)
  report_tests.blood  the tests that check your work
```

`words.blood` already contains the `WordCount` and `Report` structs and a finished
`clean_word` helper. Everything else in that file is yours.

## How it fits together

```
main.blood
  main()          parse argv -> read file -> print report
    report_file(path)  Fs.read_text -> analyze -> render
      render(report)      format the Report struct as text
      analyze(text)       count_words -> top_words -> Report
        count_words(text)   Map<str, u64>: cleaned word -> count
        top_words(map, n)   Vec<WordCount>: sorted by count desc, word asc
```

Because the functions are separate and pure (except `report_file`, which only needs
`Fs` and fails with clear errors), each piece is easy to test and reuse. `main` is
already written — read it once to see how arguments and errors flow; you do not need
to change it.

## Requirements

### 1. `count_words(text: str) -> Map<str, u64>`

- Split `text` on whitespace (`split_whitespace()`).
- Clean each raw word with `clean_word` (given): it lower-cases and keeps only ASCII
  letters and digits, so `"The,"` → `"the"`, `"blood!"` → `"blood"`, `"..."` → `""`.
- Skip words whose cleaned form is empty.
- Count occurrences in a `Map<str, u64>`. Remember map lookups return `Option`; the
  common update is `let old = counts.get_cloned(word) ?? 0` then insert the new count.

### 2. `top_words(counts: Map<str, u64>, n: u64) -> Vec<WordCount>`

- Turn the map into a `Vec<WordCount>` (you own the map parameter; you can also consume
  it, but iterating with `for_each` and cloning the key is straightforward).
- Sort by **count descending**, breaking ties by **word ascending (alphabetical)**.
  With `sort_by`, compare counts with `b.count.cmp(a.count)`; if that is `.Equal`,
  compare `a.word.cmp(b.word)`.
- Return at most the first `n` entries, in order.

### 3. `analyze(text: str) -> Report`

- Count the words.
- `total_words` is the sum of all counts (`for_each` over the map or loop over the top
  list? use the map so it is correct even if `top` is shorter).
- `unique_words` is the number of distinct words.
- `top` is the top three words (`top_words(counts, 3)`).
- Note: `top_words` takes the map by read borrow, so you can use `counts` after calling
  it.

### 4. `render(report: Report) -> str`

Produce exactly three lines, with no trailing newline:

```
Total words: <total_words>
Unique words: <unique_words>
Top words: <word> (<count>), <word> (<count>), <word> (<count>)
```

- Separate the top-word entries with `", "` (comma + space).
- If there are no top words (empty text), output `"Top words: "` and stop.
- Use `"$..."` / `"${...}"` interpolation or build the string with `push`.

### 5. `report_file(path: str) -> str` (in `main.blood`, already written as an example)

This function is complete; it shows how the pieces connect:

```blood
pub fn report_file(path: str) -> str needs { std.sys.Fs } fails { std.sys.IoError, std.Malformed } {
    let text = std.sys.Fs.read_text(path)?
    render(analyze(text))
}
```

## Running the tests

```sh
./course.sh test 01-word-report
```

The tests cover:

- `clean_word` on mixed case and punctuation (passes from the start);
- word counting, including skipping punctuation-only words;
- top-word ordering and tie-breaking;
- exact `analyze` numbers and exact rendered text for a known sentence;
- empty input;
- `report_file` under `provide { std.sys.MemFs }` (no real files used);
- a missing file turning into `std.sys.IoError`.

You can also run the actual program once the tests pass:

```sh
cd projects/01-word-report
printf 'One fish two fish red fish blue fish\n' > /tmp/story.txt
blood run -- /tmp/story.txt
blood run -- --help
```

Expected output:

```
Total words: 8
Unique words: 5
Top words: fish (4), blue (1), one (1)
```

## Hints

- `count_words`: `for raw in text.split_whitespace()`; `let word = clean_word(raw)`;
  `if !word.is_empty() { ... }`. Insert `word` (an owned `str` from `clean_word`) and
  clone only when reading a key to keep: `counts.get_cloned(word)`.
- `top_words`: `counts.for_each { word, count => all.push(WordCount { word: word.clone(), count }) }`.
  Then sort and copy the first `std.num.min(n, all.len())` into a new `Vec` using
  `all[i].word.clone()`. (You already wrote this shape in Module 05's exercises.)
- `analyze`: create the `counts` map once; sum with
  `counts.for_each { _word, count => total += count }`.
- `render`: start with `let out = "Total words: ${report.total_words}\nUnique words: ${report.unique_words}\nTop words: "`,
  then `for i in 0..report.top.len() { if i > 0 { out.push(", ") } ... }`.

If you get stuck on an ownership error like "cannot move out of index" when reading
`report.top[i]`, that is because indexing gives a view: use the fields for reading and
clone only if you need to store them.

## Stretch goals

- Add an optional `-n/--top N` flag to the CLI (`Args` struct) and thread the limit
  through `analyze`/`render` (you may need a new function rather than changing the
  tested signatures).
- Add a list of "stop words" (e.g. `the`, `a`, `and`) to ignore in `count_words` or
  `top_words`; add tests.
- Add a `--json` flag that prints `Report` using `@derive(std.Json)` instead of the
  three-line text. (Derive `std.Json` on `WordCount` and `Report`.)
- Support reading from standard input when no file is given.
- Write a separate function that reports the longest word, and test it under `MemFs`.

## Done?

Run `./course.sh test 01-word-report` until all tests pass, then try the stretch goals
or head to [Project 02](../02-expense-tracker/README.md). If you need to compare, print
the reference solution with `./course.sh solution 01-word-report`.
