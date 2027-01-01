# 14 — Files, CLI and JSON

**Goal:** build real command-line programs that read files, parse arguments, and save data as JSON.
**Time:** ~60 minutes · [← Previous](../13-effects-and-services/README.md) · [Course home](../../README.md) · [Next →](../15-concurrency/README.md)

## What you'll learn

- Reading and writing files with `std.sys.Fs` and `std.sys.write_text`
- Handling I/O failures and UTF-8 errors
- Parsing command-line arguments declaratively with `@derive(cli.Command)`
- Subcommands with a `cli.Command` enum
- Encoding and decoding your own structs and enums with `@derive(std.Json)`
- Returning exit codes from `main`

## 1. Files with `std.sys.Fs`

The filesystem is a service (Module 13). **All `Fs` operations need
`needs { std.sys.Fs }`** and may fail:

| Call | Returns | Fails with |
|------|---------|-----------|
| `std.sys.Fs.read_text(path)` | `str` (owned) | `std.sys.IoError`, `std.Malformed` |
| `std.sys.write_text(path, text)` | `()` | `std.sys.IoError` |
| `std.sys.Fs.read(path)` | `Vec<u8>` | `std.sys.IoError` |
| `std.sys.Fs.write(path, bytes)` | `()` | `std.sys.IoError` |
| `std.sys.Fs.exists(path)` | `bool` | `std.sys.IoError` |
| `std.sys.Fs.list(path)` | `Vec<DirEntry>` | `std.sys.IoError` |

`std.Malformed` for `read_text` means the bytes were not valid UTF-8. For arbitrary
binary files, use `read` and get a `Vec<u8>`.

```blood
pub fn save_note(path: str, text: str) -> () needs { std.sys.Fs } fails { std.sys.IoError } {
    std.sys.write_text(path, text)?
}

pub fn load_or(path: str, fallback: str) -> str needs { std.sys.Fs } {
    std.sys.Fs.read_text(path) ?? fallback
}
```

`load_or` handles **both** failure kinds with `??`: missing file and invalid UTF-8
both give the fallback. `save_note` propagates the error with `?`.

For fine-grained control (append, read part of a file, avoid loading huge files), the
`Fs` service also has `open` returning a linear `std.os.Fd` with methods like
`write_all` and `close_quiet`, plus `defer` to guarantee closing. Most application code
can stay with `read_text`/`write_text`.

### Testing file code without touching disk

Module 13 introduced `provide { std.sys.MemFs }`. Every function above is tested
against an in-memory filesystem with normal paths (`"/a.txt"`), and nothing is written
to your real machine:

```blood
test "save and load under MemFs" {
    provide { std.sys.MemFs } {
        save_note("/note.txt", "hello")?
        assert load_or("/note.txt", "missing") == "hello"
        assert load_or("/absent.txt", "missing") == "missing"
    }
}
```

## 2. Command-line arguments

`std.os.args()` returns the `Vec<str>` of user arguments. It does **not** include the
program name: `std.os.args()[0]` is the first argument. It needs `std.sys.Env`
(reading arguments is an environment effect), so `main` declares
`needs { std.sys.Env, ... }`.

You could parse arguments by hand (`args.len()`, `args[0]`, comparisons), but Blood
can generate a parser from a struct or enum with `@derive(cli.Command)`.

### A command from a struct

```blood
@derive(cli.Command)
pub struct RepeatArgs {
    @cli.Command(short: "n", default: "1", help: "How many times to repeat")
    times: u64,
    @cli.Command(help: "Upper-case the text")
    uppercase: bool,
    @cli.Command(positional: true, help: "Text to repeat")
    text: str,
}
```

This describes a command with:

- `-n N` / `--times N` (an option with a default of `"1"`; the generated parser
  converts the text to `u64`),
- `--uppercase` (a boolean field is automatically a flag),
- one positional argument `text` (marked `positional: true`).

Parsing is a function call:

```blood
let args = cli.parse<RepeatArgs>(["-n", "2", "--uppercase", "hi"])?
assert args.times == 2
assert args.uppercase
assert args.text == "hi"
```

- `cli.parse<T>(argv)` returns a value of type `T` or fails with a CLI usage error.
- It automatically provides `--help` / `-h`: running the program with `--help` prints
  a generated usage message built from your `help` strings and defaults.
- `cli.report(error)` formats a parse error for humans and returns an exit code `u8`
  (suitable for returning from `main`).

### Subcommands from an enum

A `cli.Command` enum describes subcommands, each variant with its own options and
positionals:

```blood
@derive(cli.Command)
pub enum Command {
    @cli.Command(help: "Add an item: add <name> <count>")
    Add {
        @cli.Command(positional: true, help: "Item name")
        name: str,
        @cli.Command(positional: true, help: "How many")
        count: u64,
    },
    @cli.Command(help: "List items")
    List,
    @cli.Command(help: "Show a summary")
    Summary,
}
```

`cli.parse<Command>(["add", "apples", "3"])?` produces a `Command` you inspect with
`match` or `is` (Module 07). The Project 02 Expense Tracker uses exactly this pattern.

### A complete CLI `main`

```blood
pub fn main() -> u8 needs { std.sys.Env, std.sys.Stdio } {
    let args = try {
        cli.parse<RepeatArgs>(std.os.args())?
    } catch {
        e => return cli.report(e),
    }
    // ... use args ...
    0
}
```

- Returning `u8` from `main` sets the process exit code: `0` is success, anything else
  is a failure code. This lets shell scripts and scripts that call you test success.
- `try { ... } catch { e => return cli.report(e) }` handles parse errors (wrong flags,
  missing argument, bad number) by printing usage and returning the code from
  `cli.report`.
- Keep error messages on standard error (`std.sys.Stdio.eprintln`) and data on
  standard output (`write_out`). `eprintln` appends a newline and does not fail.

## 3. JSON with `@derive(std.Json)`

JSON is the standard format for configuration files and small data stores. Attach
`@derive(std.Json)` to a struct or enum and Blood generates both directions:

```blood
@derive(std.Json, Eq, Show)
pub struct Todo {
    id: u64,
    title: str,
    done: bool = false,
}

@derive(std.Json, Eq, Show)
pub struct TodoList {
    items: Vec<Todo>,
}

let list = TodoList { items: [Todo { id: 1, title: "Learn Blood" }] }
let text = std.json.encode(list)
// {"items":[{"id":1,"title":"Learn Blood","done":false}]}

let back = std.json.decode<TodoList>(text)?
assert back == list
```

- `std.json.encode(value)` returns a `str` of JSON. Field order follows the struct
  declaration. Fields with defaults are always emitted.
- `std.json.decode<T>(text)` parses and returns `T`; it fails with `std.json.Bad` on
  invalid JSON, missing required fields, or wrong types. Use `?` to propagate or
  `??` / `catch` to handle.
- When decoding, missing fields use their declared defaults (`done` above can be
  omitted in input JSON). Missing fields with no default are an error.
- Enums are encoded using variant names: a unit variant becomes a string
  (`Status.Open` → `"Open"`), and a variant with fields becomes an object keyed by the
  variant name (`Status.Failed { code: 3 }` → `{"Failed":{"code":3}}`).
- Optional fields use `Option<T>` (`.None` encodes as `null`). Fields can be renamed
  or omitted when empty with attributes:
  `@std.Json(rename: "target")` and `@std.Json(omit_empty: true)` on the field.
- JSON is just one derive. The same struct can also derive `cli.Command`,
  `std.Show`, `Eq`, and so on.

### Saving JSON to a file

Combine the previous two sections:

```blood
pub fn save_list(path: str, list: TodoList) needs { std.sys.Fs } fails { std.sys.IoError } {
    std.sys.write_text(path, std.json.encode(list))?
}

pub fn load_list(path: str) -> TodoList needs { std.sys.Fs } fails { std.sys.IoError, std.Malformed, std.json.Bad } {
    let text = std.sys.Fs.read_text(path)?
    std.json.decode<TodoList>(text)?
}

pub fn load_or_empty(path: str) -> TodoList needs { std.sys.Fs } {
    load_list(path) ?? TodoList { items: [] }
}
```

`load_list` lists **all three** failures it can produce. `load_or_empty` collapses
them with `??` into a sensible default — ideal for first-run behavior when the data
file does not exist yet.

## 4. Your exercises

Open [`main.blood`](main.blood). The structs and `main` are provided; implement the
functions and the CLI result builder.

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `encode_list(list: TodoList) -> str` | JSON-encode the list |
| 2 | `decode_list(text: str) -> TodoList fails { std.json.Bad }` | Decode JSON text with `?` |
| 3 | `save_list(path, list)` (needs Fs, fails IoError) | Write encoded JSON to a file |
| 4 | `load_list(path)` (needs Fs, fails IoError, Malformed, json.Bad) | Read the file and decode |
| 5 | `load_or_empty(path) -> TodoList` (needs Fs) | Load or empty list on any failure |
| 6 | `run_repeat(args: RepeatArgs) -> str` | Repeat `text` `times` times, separated by spaces; upper-case each piece when `uppercase` is true |

`RepeatArgs` (with `-n/--times`, `--uppercase`, positional `text`) and `main` are
already written and tested. Run the tests with `./course.sh test 14`, then try the
program from the module folder:

```sh
blood run -- -n 3 --uppercase hello      # prints: HELLO HELLO HELLO
blood run -- --help                      # generated help text
```

### Hints

- 1: `std.json.encode(list)`.
- 2: `std.json.decode<TodoList>(text)?`.
- 3: `std.sys.write_text(path, encode_list(list))?`.
- 4: `let text = std.sys.Fs.read_text(path)?`, then `decode_list(text)?`.
- 5: `load_list(path) ?? TodoList { items: [] }`.
- 6: loop `for i in 0..args.times`; push a space before every piece except the first;
  choose `piece = if args.uppercase { std.text.upper(args.text) } else { args.text.clone() }`.
  When `times == 0`, return `""`.

## Stretch goals

- Add a `--verbose` flag to `RepeatArgs` and print extra diagnostics to stderr when it
  is set. Update `main` and add a test.
- Add a second subcommand to a small scratch CLI (for example `upper` and `lower`) and
  parse both with `cli.parse`.
- Save a `TodoList` to a file, manually inspect the JSON, then change the file and load
  it back. Try removing `"done"` from a JSON item and confirm the default applies.
- Add `@std.Json(rename: "text")` to `title` and see the JSON key change.

## Key takeaways

- `std.sys.Fs.read_text` / `std.sys.write_text` handle text files and fail with
  `IoError` (plus `Malformed` for invalid UTF-8); test with `provide { std.sys.MemFs }`.
- `@derive(cli.Command)` on a struct gives options (`short`, `default`), boolean flags,
  and positionals; on an enum it gives subcommands; `cli.parse<T>(argv)` parses;
  `cli.report(err)` prints usage and yields an exit code.
- `@derive(std.Json)` gives `std.json.encode` / `decode`; failures are `std.json.Bad`;
  defaults fill missing fields when decoding.
- `pub fn main() -> u8` returns the process exit code; `?` + `catch` handle failures
  with good messages.
