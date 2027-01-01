# Blood From Zero

A hands-on, project-based course that takes you from **no Blood knowledge** to writing
real, tested Blood programs. Lessons are short, every concept comes with runnable code,
and every module ends with exercises checked by the compiler and a test suite.

You do not need to know Rust, C, or functional programming. A little experience with
Python, Go, or shell scripting is plenty — every idea is explained from first principles.

> **Blood is early pre-alpha software** (this course is tested with **v0.0.29**). The
> language changes quickly and has no backward-compatibility promise before 1.0. Do not
> use Blood for anything you depend on yet; do use it to learn a fascinating language.
> Every `package.blood` here pins `toolchain: "0.0.29"` so the course keeps working even
> after newer releases appear.

---

## What you will learn

By the end you will be able to:

- read and write Blood confidently: values, types, functions, control flow, strings,
  `Vec`, `Map`, `Set`, structs, enums, pattern matching;
- handle failure the Blood way: `Option`, `Result`, `fails`, `?`, `??`, `try`/`catch`;
- understand **ownership and borrowing** without lifetime annotations — and why the
  compiler rejects some programs;
- write generic code, traits, and `@derive` implementations;
- use closures and higher-order functions;
- test effectively: unit tests, seeded tests, property tests, refinement types, contracts;
- declare effects with `needs`, swap implementations with `provide`, and build your own
  **services** and **layers**;
- read files, parse command-line arguments, and encode/decode JSON;
- write structured concurrent code with tasks, `all`, `race_ok`, and scopes;
- build two complete command-line applications with JSON persistence and test suites.

---

## What you need

- A computer running **macOS 15+ (Apple Silicon)** or **Linux (x86-64 or arm64)**.
  Windows is experimental in Blood; use WSL if you are on Windows.
- Linux also needs glibc 2.27+, Clang 16+, and a reasonably modern CPU.
- A terminal and a text editor (VS Code, Zed, Neovim, or anything else — see the
  [editor setup](https://github.com/anomalyco/blood/tree/dev/editors)).
- About **25–40 hours** for the whole course, or 1–2 hours per module.

## Install Blood

```sh
curl -fsSL https://blood-lang.org/install.sh | sh
export PATH="$HOME/.blood/bin:$PATH"
```

Check it works:

```sh
blood --version
```

If you prefer to read before installing, the official website
<https://blood-lang.org> has interactive demos, and <https://blood.school> has a
playground. Then come back and start Module 01.

The course helper script adds `~/.blood/bin` to `PATH` for you, so after the install
above you can use `./course.sh` directly.

---

## How to use this repository

```sh
cd blood-from-zero

./course.sh list          # show all modules and projects
./course.sh test 1        # run the tests for module 01
./course.sh run 1         # run module 01's program
./course.sh solution 1    # print the reference solution when you are stuck
./course.sh verify        # check that every starter compiles and every solution passes
```

`1`, `01`, and `01-hello-blood` all identify the same module.

Every lesson lives in its own folder and is a real Blood package:

```
modules/05-collections/
  README.md        ← the lesson, examples, and exercise instructions
  package.blood    ← package manifest (already set up)
  main.blood       ← YOU edit this file: stubs with `// TODO` and tests at the bottom
solutions/
  05-collections/  ← the reference solution (same tests, passing)
projects/
  01-word-report/  ← a larger multi-file program to build
```

The workflow for each module:

1. Read `README.md`.
2. Open `main.blood` and implement the `TODO`s.
3. Run `./course.sh test <number>` (or `cd` into the module and run `blood test`).
4. Read the failures. The tests tell you exactly what is expected.
5. Stuck? Read the hints, re-read the lesson, then run `./course.sh solution <number>`.
6. When all tests pass, try the **stretch goals** or move on.

The first time a starter compiles it is **supposed** to fail its tests — that is your
to-do list. `./course.sh verify` confirms the course itself is healthy: starters
typecheck, and every reference solution passes.

### Stuck on a compiler error?

Blood's diagnostics are friendly and usually tell you the fix. Keep
[`TROUBLESHOOTING.md`](TROUBLESHOOTING.md) open for the most common ones
(`untyped_literal`, `moved_read_param`, `convention_mismatch`, duplicate test names,
and more). [`CHEATSHEET.md`](CHEATSHEET.md) is a one-page syntax reference.

---

## Course map

### Part 1 — Foundations

| # | Lesson | You will learn | Time |
|---|--------|----------------|------|
| 01 | [Hello, Blood](modules/01-hello-blood/README.md) | packages, namespaces, functions, strings, `main`, tests, `blood` commands | 30 min |
| 02 | [Values and Types](modules/02-values-and-types/README.md) | `let`, integers, floats, `bool`, tuples, `const`, conversions, overflow | 45 min |
| 03 | [Functions and Control Flow](modules/03-functions-and-control/README.md) | `if`/`else` expressions, `while`, `for`, `loop`/`continue`/`break`, early `return` | 50 min |
| 04 | [Strings and Text](modules/04-strings/README.md) | interpolation, splitting, trimming, slicing (`view str`), building strings, chars | 45 min |
| 05 | [Collections](modules/05-collections/README.md) | `Vec`, `Map`, `Set`, iteration, sorting, `map`/`filter`/`fold`, comprehensions | 60 min |

### Part 2 — Thinking in Blood

| # | Lesson | You will learn | Time |
|---|--------|----------------|------|
| 06 | [Structs and Methods](modules/06-structs/README.md) | structs, fields, defaults, `mut` methods, companion functions, `@derive` | 50 min |
| 07 | [Enums and Pattern Matching](modules/07-enums-and-matching/README.md) | enums with data, exhaustive `match`, `is`, `let ... else`, or-patterns | 55 min |
| 08 | [Option, Result and Errors](modules/08-errors-and-options/README.md) | `Option`, `fails`, `fail`, `?`, `??`, `try`/`catch`, custom errors | 60 min |
| 09 | [Ownership and Borrowing](modules/09-ownership/README.md) | owners, views, read/mut borrows, `move`, `.clone()`, the borrow checker | 75 min |
| 10 | [Generics, Traits and Derives](modules/10-generics-and-traits/README.md) | generic functions/structs, traits, `impl`, default methods, more derives | 60 min |
| 11 | [Closures and Higher-Order Functions](modules/11-closures/README.md) | closure syntax, function-typed parameters, `sort_by`, stored functions | 45 min |

### Part 3 — Building Real Programs

| # | Lesson | You will learn | Time |
|---|--------|----------------|------|
| 12 | [Testing, Refinement and Contracts](modules/12-testing-and-verification/README.md) | test blocks, seeded and property tests, `where` types, `requires`/`ensures` | 50 min |
| 13 | [Effects and Services](modules/13-effects-and-services/README.md) | `needs`, `provide`, fake clocks/files/env, custom `service` and `layer` | 60 min |
| 14 | [Files, CLI and JSON](modules/14-files-cli-json/README.md) | `std.sys.Fs`, `@derive(cli.Command)`, `@derive(std.Json)`, exit codes | 60 min |
| 15 | [Structured Concurrency](modules/15-concurrency/README.md) | `Tasks`, `par_map`, `all`, `scope`/`fork`, `race_ok`, deterministic tests | 45 min |

### Part 4 — Projects

| # | Project | What you build | Time |
|---|---------|----------------|------|
| 01 | [Word Report](projects/01-word-report/README.md) | a multi-file CLI that reads a text file and reports word counts and top words | 90 min |
| 02 | [Expense Tracker](projects/02-expense-tracker/README.md) | a ledger with categories, summaries, JSON persistence, error handling and a `cli` subcommand interface | 2–3 hours |
| ★ | [Final Capstone](CAPSTONE.md) | a self-directed project brief to prove you can build something of your own | open-ended |

### Progress tracker

Copy this list into your notes and tick items off as their tests pass:

- [ ] 01 Hello, Blood
- [ ] 02 Values and Types
- [ ] 03 Functions and Control Flow
- [ ] 04 Strings and Text
- [ ] 05 Collections
- [ ] 06 Structs and Methods
- [ ] 07 Enums and Pattern Matching
- [ ] 08 Option, Result and Errors
- [ ] 09 Ownership and Borrowing
- [ ] 10 Generics, Traits and Derives
- [ ] 11 Closures and Higher-Order Functions
- [ ] 12 Testing, Refinement and Contracts
- [ ] 13 Effects and Services
- [ ] 14 Files, CLI and JSON
- [ ] 15 Structured Concurrency
- [ ] Project 01 — Word Report
- [ ] Project 02 — Expense Tracker
- [ ] Final Capstone

---

## Suggested study rhythm

- **Do not just read.** Type the examples, then implement each exercise before looking
  at the solution. Reading code feels easy; writing it is where learning happens.
- **Break things on purpose.** Delete a `mut`, pass `move` where you should not, forget
  a `?`, change a type. Read what the compiler says — Blood has excellent diagnostics.
- **Run the tests often.** `blood test` is incremental and fast.
- **One module per sitting** is a good pace. Modules 09 (ownership) is the hardest
  conceptual step; take your time and re-read it after a break.
- **Projects are the point.** Modules 01–15 give you the pieces; the projects show how
  they fit together in multi-file programs.

## Where Blood comes from

Blood is created by Anomaly (the team behind OpenCode). It compiles to native code and
WebAssembly, checks ownership at compile time with no garbage collector, tracks effects
in function signatures, and has built-in tooling for testing, property tests and model
checking. It is MIT licensed.

- Website and interactive demos: <https://blood-lang.org>
- Source, full guides and examples: <https://github.com/anomalyco/blood>
- Beginner playground and lessons: <https://blood.school>
- Community: the Discord linked from the website

Once you finish this course, `blood guide` (try `blood guide language`,
`blood guide ownership`, `blood guide effects`, `blood guide std`) is the offline
reference that ships with the compiler.

Now go start [Module 01](modules/01-hello-blood/README.md). Welcome to Blood!
