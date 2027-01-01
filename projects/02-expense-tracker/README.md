# Project 02 — Expense Tracker

**Goal:** build a capstone command-line application that combines everything from the
course: data modeling, collections, error handling, ownership, traits, closures, JSON,
files, CLI parsing, and a full test suite.
**Time:** 2–3 hours · [← Previous project](../01-word-report/README.md) · [Course home](../../README.md) · [Final capstone brief →](../../CAPSTONE.md)

## What you'll build

A ledger for personal expenses stored as JSON on disk.

```sh
# from projects/02-expense-tracker after your tests pass:
EXPENSE_FILE=/tmp/expenses.json blood run -- add 1250 food "Lunch"
# added expense #1
EXPENSE_FILE=/tmp/expenses.json blood run -- add 600 transport "Bus"
# added expense #2
EXPENSE_FILE=/tmp/expenses.json blood run -- list
# #1  $12.50  Food  Lunch
# #2  $6.00  Transport  Bus
EXPENSE_FILE=/tmp/expenses.json blood run -- summary
# Expenses: 2
# Total: $18.50
# Food: $12.50
# Transport: $6.00
# Fun: $0.00
# Other: $0.00
```

Subcommands:

| Command | Effect |
|---------|--------|
| `add <cents> <category> <note>` | Validate, assign the next id, append the expense, save |
| `list` | Print every expense, one per line |
| `summary` | Print totals overall and per category |

Amounts are stored in **cents** (`u64`), never floating point — money and floats do
not mix well.

## Files

```
projects/02-expense-tracker/
  package.blood        manifest (already set up)
  model.blood          ← YOU edit: categories, formatting, totals, summarize, render_list
  ledger.blood         ← YOU edit: add_expense, remove_expense
  store.blood          ← YOU edit: JSON encode/decode and save/load
  main.blood           CLI (`Command` enum), run_command, main (already complete)
  expense_tests.blood  the tests that check your work
```

`model.blood` already defines the data model and errors:

- `Category { Food, Transport, Fun, Other }` (derives `Copy, Eq, Show, std.Json`)
- `Expense { id, amount_cents, category, note }`
- `Ledger { expenses: Vec<Expense>, next_id: u64 = 1 }`
- `LedgerError { ZeroAmount, EmptyNote, NotFound(u64) }`

`main.blood` is written and shows how everything fits: it parses CLI subcommands, loads
the ledger (or starts fresh), calls `run_command`, prints messages, saves on success,
and returns an exit code. Read it once before starting; you will not need to change it.

## Part 1 — `model.blood` (pure data and formatting)

Implement these class-friendly methods and pure functions. Nothing here touches files,
the clock, or the network: it is easy to test.

### 1. `Category.label(c: Category) -> str`

`"Food"`, `"Transport"`, `"Fun"`, `"Other"`. A `match` over all four variants.

### 2. `Category.from_str(text: str) -> Option<Category>`

Accept categories case-insensitively with optional surrounding whitespace:
`"food"`, `" Food "`, `"TRANSPORT"`, `"Fun"`, `"other"` all work. Anything else →
`.None`.

*Hint:* `let key = std.text.lower(text.trim())` (owned `str`) and `match key { "food" => .Some(.Food), ... _ => .None }`.

### 3. `format_cents(cents: u64) -> str`

Format a non-negative number of cents as dollars with exactly two decimals and a leading
`$`:

| Input | Output |
|-------|--------|
| 0 | `$0.00` |
| 5 | `$0.05` |
| 99 | `$0.99` |
| 100 | `$1.00` |
| 1250 | `$12.50` |
| 123456 | `$1234.56` |

No thousands separators. Build the string incrementally (`let out = "$"`,
`out.push("${cents / 100}")`, ...) and handle the leading zero when `cents % 100 < 10`.

### 4. `total_cents(ledger: Ledger) -> u64`

Sum `amount_cents` for every expense in the ledger.

### 5. `total_for(ledger: Ledger, category: Category) -> u64`

Sum only expenses whose `category == category`. (`Category` derives `Eq`.)

### 6. `summarize(ledger: Ledger) -> str`

Exactly these six lines, **no trailing newline**:

```
Expenses: <ledger.expenses.len()>
Total: <format_cents(total_cents(ledger))>
Food: <format_cents(total_for(ledger, Category.Food))>
Transport: <...>
Fun: <...>
Other: <...>
```

*Hint:* start with the first two lines and `\n` separators; then loop
`let cats: Vec<Category> = [.Food, .Transport, .Fun, .Other]` and append each
`"${c.label()}: ${format_cents(total_for(ledger, c))}"` separated by `"\n"`.

### 7. `render_list(ledger: Ledger) -> str`

- Empty ledger → `"No expenses."`.
- Otherwise one line per expense, joined by `\n` (no trailing newline), with **two
  spaces** between columns:

```
#<id>  $<amount>  <Category>  <note>
```

For example: `#1  $12.50  Food  Lunch`.

*Hint:* `let e = ledger.expenses[i]` creates a **view** of the element (indexing does
not copy); read `e.id`, `e.amount_cents`, `e.category`, `e.note` from it.

## Part 2 — `ledger.blood` (state-changing operations)

### 8. `add_expense(mut ledger: Ledger, amount_cents: u64, category: Category, note: str) -> u64 fails { LedgerError }`

Rules, in order:

1. If `amount_cents == 0`, `fail .ZeroAmount`.
2. Trim the note and make it owned: `let cleaned = note.trim().clone()`.
3. If `cleaned.is_empty()`, `fail .EmptyNote`.
4. Take `id = ledger.next_id`, increment `ledger.next_id`, push a new `Expense`
   (`id`, `amount_cents`, `category`, `note: cleaned`), and return `id`.

The function takes `mut ledger` so the caller sees the new expense and `next_id`.

### 9. `remove_expense(mut ledger: Ledger, id: u64) -> u64 fails { LedgerError }`

Find the index of the expense with that id; if none exists, `fail .NotFound(id)`.
Remove it from the vector and return its `amount_cents`.

*Hint:* find the index with a stateful loop:

```blood
let idx = loop (i: u64 = 0) {
    if i >= ledger.expenses.len() {
        fail .NotFound(id)
    }
    if ledger.expenses[i].id == id {
        break i
    }
    continue(i + 1)
}
```

Then remove: `ledger.expenses.remove(idx)` returns the removed `Expense` or fails
`std.NotFound`. Since we just found `idx`, that failure cannot happen; handle it with
`catch { std.NotFound { .. } => return fail .NotFound(id) }` to translate it back into
our error type:

```blood
let removed = ledger.expenses.remove(idx) catch {
    std.NotFound { .. } => return fail .NotFound(id),
}
removed.amount_cents
```

(`main.blood` does not currently expose a `remove` subcommand, but the function is
tested; the stretch goals invite you to add the subcommand.)

## Part 3 — `store.blood` (JSON persistence)

`Ledger`, `Expense`, and `Category` already derive `std.Json`. Wrap the calls.

### 10. `encode_ledger(ledger: Ledger) -> str`

`std.json.encode(ledger)`.

### 11. `decode_ledger(text: str) -> Ledger fails { std.json.Bad }`

`std.json.decode<Ledger>(text)?`.

### 12. `save_ledger(path: str, ledger: Ledger) needs { std.sys.Fs } fails { std.sys.IoError }`

Encode and write with `std.sys.write_text(path, ...)?`.

### 13. `load_ledger(path: str) -> Ledger needs { std.sys.Fs } fails { std.sys.IoError, std.Malformed, std.json.Bad }`

Read text with `std.sys.Fs.read_text(path)?`, then decode with `decode_ledger(text)?`.
The failure row lists all three errors it can produce.

### 14. `load_or_new(path: str) -> Ledger needs { std.sys.Fs }`

`load_ledger(path) ?? Ledger { expenses: [] }`. Missing file, unreadable file, invalid
UTF-8, or corrupt JSON all start a fresh ledger (with `next_id` defaulting to 1).

## Running the tests

```sh
./course.sh test 02-expense-tracker
```

The 13 test blocks cover:

- adding expenses: ids increment, notes are trimmed, the ledger is updated (and
  `next_id` starts at 1);
- rejecting zero amounts and whitespace-only notes without changing the ledger;
- removing by id and failing `NotFound` for unknown ids;
- `format_cents` for zero, small cents, whole dollars, and large values;
- totals overall and per category;
- exact `render_list` and `summarize` output;
- case-insensitive category parsing and labels;
- JSON round trip with exact encoded text, plus `std.json.Bad` on garbage;
- save/load/load-or-new with `provide { std.sys.MemFs }`, including missing and corrupt
  files;
- CLI parsing for `add`, `list`, `summary`;
- `run_command` printing the right output under `provide { std.sys.Stdio.Capture }`;
- `run_command` returning exit code 1 on bad category, zero amount, or blank note,
  without touching the ledger.

Once everything passes, try the program end to end (from the project folder):

```sh
rm -f /tmp/expenses.json
EXPENSE_FILE=/tmp/expenses.json blood run -- add 1250 food "Lunch"
EXPENSE_FILE=/tmp/expenses.json blood run -- add 600 transport "Bus"
EXPENSE_FILE=/tmp/expenses.json blood run -- list
EXPENSE_FILE=/tmp/expenses.json blood run -- summary
EXPENSE_FILE=/tmp/expenses.json blood run -- --help
```

## Hints and common traps

- **`@derive(Copy)` with `str` fields is rejected** (`invalid_copy`). `Expense` is not
  `Copy` (it contains a `note: str`), and that is fine: index into `ledger.expenses`
  and read fields through the view instead of copying the whole element.
- **`mut` at call sites:** `add_expense(mut ledger, ...)` needs `mut` because the
  function signature marks `ledger` as `mut`. `total_cents(ledger)` is a plain read and
  takes no keyword. If you mix them up, the compiler's `convention_mismatch` message
  tells you which to add or drop.
- **`fail .Variant`:** the dot shorthand works when the function declares exactly one
  error type (like `add_expense` and `remove_expense`). With multiple error types
  (`parse_score`-style), qualify the error type. Here `LedgerError` is the only error
  type in the `fails` rows of the ledger functions.
- **Catch arms name their error type:** `LedgerError.ZeroAmount => ...`, not
  `.ZeroAmount => ...`. For `std.NotFound { .. }` and `std.json.Bad { .. }`, use the
  struct/variant pattern with `{ .. }`.
- **Building strings:** push `"$id"` interpolations or pieces; `format_cents` can be
  built with `let out = "$"` then `out.push("${cents / 100}")`, etc.
- **Map & closures:** for `total_cents` you can use a plain `for e in ledger.expenses`
  loop and a `let total: u64 = 0` counter, or `fold`. For `render_list`, a `for i in 0..ledger.expenses.len()`
  loop with a newline separator is simplest.
- **`summarize` line separators:** no trailing newline. The CLI `main` appends one when
  printing with `write_out("${...}\n")`.

## Stretch goals

- Add a `remove <id>` subcommand to `Command` and `run_command`, using your
  `remove_expense`. Add a CLI test.
- Add a `list --category food` filter option to the `list` subcommand.
- Add a `--month`/date field? (You would need a date representation; strings are fine.)
- Support negative adjustments? Add an `Income` category or allow signed amounts;
  think about how that changes totals and formatting.
- Export a CSV of the ledger (`std.json` is done; CSV can be built with plain strings).
- Add `@derive(std.Json)` output for a report command that prints the summary as JSON.
- Use a custom service (Module 13) to abstract storage, with a `MemFs`-backed layer and
  a real-filesystem layer.

## Done?

All tests passing means you have built, tested, and wired a realistic CLI application
in Blood. Compare with `./course.sh solution 02-expense-tracker` if needed, then take on
the [Final Capstone](../../CAPSTONE.md) brief.
