# Final Capstone — Build Something of Your Own

You have finished the modules and two guided projects. Now build a complete Blood
application from a blank folder, using the same habits: model first, small pure
functions, tests with fakes, then wire the CLI.

There is no starter or reference solution for this one. Pick **one** brief (or invent
your own) and aim for the checklist below. Budget 4–8 hours.

## Choose a project

### Option A — Personal Library CLI

Track books you own and want to read.

- `library add <title> <author> [--pages N]` — add a book (ids auto-assigned, title and
  author trimmed; reject empty title/author).
- `library list [--read|--unread]` — list books with status.
- `library read <id>` — mark a book read (reject unknown id).
- `library stats` — counts by status, total pages, pages read, longest book.
- JSON persistence in a file from an env var (`LIBRARY_FILE`), subcommands via
  `@derive(cli.Command)`.

### Option B — Habit Tracker

Track daily habits and streaks.

- Model a `Habit` (name, completions represented as a `Vec<u64>` of days or a `Set`),
  and add operations: `check <name> <day>`, `uncheck`, `streak <name>`, `report`.
- Pure functions compute the longest streak and completion rate; test them with
  property tests (streak >= 0, adding then removing a day restores the set, etc.).
- Persist to JSON, load with defaults when missing/corrupt, CLI subcommands.

### Option C — Study Queue / Flashcard Scheduler

A tiny spaced-repetition queue.

- A `Card` has an id, front, back, and a `Box`/level; a review operation promotes or
  resets the level and records due day.
- `queue review <id> --good|--again` updates the card; `queue due <day>` lists it.
- Add a pure model, JSON persistence, a custom error enum, and thorough tests with
  `provide { std.sys.MemFs }` and `Stdio.Capture`.
- Stretch: use `std.tasks.par_map` to compute statistics over a large card list.

### Option D — Your own idea

Any small tool with saved data and at least two commands: a recipe box, workout log,
invoice generator, bug tracker, reading list, D&D character sheet manager, etc.
Show it to someone — that is the best test of a CLI.

## Requirements checklist

Your project should demonstrate:

- [ ] **Package:** a new `blood new`-style package (or folder with `package.blood`
      pinning `toolchain: "0.0.29"`) with a `namespace`.
- [ ] **Data model:** at least one `struct` and one `enum` with payload data; sensible
      derives (`Copy` only where valid; `Eq`, `Show`, `std.Json`, ...). A custom error
      enum or struct.
- [ ] **Pure core:** several pure functions handling the interesting logic (validation,
      totals, formatting, sorting/ranking) with no I/O.
- [ ] **Effects at the edges:** `needs { ... }` / `fails { ... }` on functions that read
      files, the env, the clock, or print; pure functions have none.
- [ ] **Ownership:** mindful use of read borrows, `mut` parameters for in-place updates,
      `move` where ownership transfers, `.clone()` only where a second owner is needed.
      No unnecessary `Copy` attempts on types with `str`/`Vec`.
- [ ] **CLI:** `@derive(cli.Command)` with subcommands and at least one flag or optional
      argument; `cli.parse`, `cli.report`, and `pub fn main() -> u8` returning exit codes
      (0 success, non-zero for user errors).
- [ ] **Persistence:** JSON via `@derive(std.Json)`, stored in a file named by an env var
      or a positional argument; missing/corrupt data handled gracefully (fresh start or
      clear error + exit code 1).
- [ ] **Error handling:** user-facing errors produce helpful stderr messages and exit
      code 1; no panics/traps for bad input; failures propagated with `?` or handled with
      `catch` / `??`.
- [ ] **Tests:** at least 10 meaningful test blocks covering normal cases, edge cases
      (empty input, missing ids, invalid data), formatting, errors, JSON round trips,
      and CLI parsing. Include at least one seeded/property test with `std.Tape` and at
      least one test using `MemFs`/`Stdio.Capture`/`Clock.Test`.
- [ ] **Code organization:** split into files by responsibility (model, operations,
      storage, main) under one namespace; small functions with clear names; comments
      only where they explain *why*.

## Suggested milestones

1. **Design the data** (30 min): write the structs/enums and the list of operations on
   paper. Decide what can fail and with which error types.
2. **Model + pure functions + tests** (60–90 min): implement formatting, totals,
   lookups, validation. Get tests green.
3. **Persistence** (30–45 min): JSON encode/decode, save/load with `MemFs` tests,
   load-or-default behavior, corrupt-file test.
4. **CLI** (45–60 min): define `Command` enum, implement `run_command`, test parsing and
   output with `Stdio.Capture`, wire `main` with env var path and exit codes.
5. **Polish** (30 min+): help strings, error messages, edge cases, run `blood check`
   and `blood lint`, run the real binary with a real temp file, demo it, write a short
   README for your project.

## Definition of done

```sh
blood check          # clean
blood test           # all tests pass
blood lint           # optional, but aim for no warnings
blood run -- --help  # helpful help text
# real session with a temp data file works end to end
```

## Rubric (100 points)

| Area | Points | What "full marks" looks like |
|------|--------|------------------------------|
| Model & types | 15 | Enums/structs fit the domain; impossible states unrepresentable; derives sensible |
| Pure logic & correctness | 20 | Edge cases handled (empty, zero, duplicates, missing ids); totals/formatting exact |
| Ownership & conventions | 15 | Clear read/mut/move choices; minimal clones; no `Copy` misuse |
| Errors & exit codes | 15 | Custom errors, good messages on stderr, non-zero exit, no traps for user mistakes |
| CLI & UX | 10 | Subcommands, flags, defaults, `--help`, env/args config |
| Persistence | 10 | JSON round trip, missing/corrupt file handled, atomic-enough writes |
| Tests | 10 | Broad coverage, properties, fakes (`MemFs`, `Capture`), determinism |
| Presentation | 5 | README, organized files, readable naming |

## After the capstone

You now know the core of Blood well enough to explore on your own:

- **HTTP APIs and clients** — `blood guide http`; the `http` package has `@derive(http.Api)`
  and testable routers/clients.
- **Model checking** — `pkg/verify` (`blood pkg add verify --test`) for state-machine
  proofs with shortest counterexample paths.
- **Native UIs** — `pkg/ui` draws native windows and runs on macOS, Linux, and the web.
- **More concurrency** — channels, mutexes, `Shared<T>`, timeouts from
  `blood guide concurrency`.
- **Reading the language guide** — `docs/guide/` in the Blood repository, or
  `blood guide <topic>` offline.
- **Contributing** — Blood welcomes bug reports and ideas via GitHub issues (it is not
  taking outside pull requests currently).

Show someone what you built. Then build the next thing.
