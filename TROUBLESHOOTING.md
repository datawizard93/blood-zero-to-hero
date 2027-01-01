# Troubleshooting

Blood's compiler diagnostics are unusually helpful: the first line names the error
(`[check] rejected unhandled_failure: ...`), the caret points at the expression, and
the `hint:` line usually tells you the exact fix. **Read the whole message before
googling.**

This page lists the errors and traps you are most likely to meet in this course, what
they mean, and how to fix them.

## First aid

```sh
blood check                  # only typecheck (fast)
blood test -k some words     # run only matching tests
blood test --failed          # rerun the last failures
blood test --show-output     # see dbg(...) and printed output
blood test --list            # list test names
dbg(expr)                    # print a value + location, return it unchanged
blood map --sig 'std.text.*' # look up function signatures
blood show --docs std.sys.Fs # read docs for a symbol
blood guide traps            # built-in list of gotchas
```

- Are you in the right folder? `blood test` needs a `package.blood` in the current
  directory or a parent. Use `./course.sh test <target>` from the course root if unsure.
- Did you edit `main.blood`? The tests for each module are at the bottom of that same
  file; for projects they are in `*_tests.blood`.
- Run `./course.sh verify` only if you want to check the course itself; it does not
  check your edits (it checks the files in `solutions/`).

## Install and run

**`blood: command not found`** — add it to PATH: `export PATH="$HOME/.blood/bin:$PATH"`
(or open a new terminal after installing, and make sure your shell profile has the
line).

**Blood tries to download another toolchain** — every course package pins
`toolchain: "0.0.29"`. Blood will offer to fetch that version. Accept it, or install it
explicitly with `blood toolchain install 0.0.29`. Future Blood versions may change
syntax; the pin keeps the course working.

**`blood run` says there is no entry / refuses outside a package** — only modules 01,
14, 15? and the projects have a program entry. Most modules are exercise libraries
tested with `blood test`. Run `./course.sh run 1`, `./course.sh run 14`, or
`./course.sh run 01-word-report -- /path/file.txt`. Args after `--` go to the program.

**Program output doesn't show in tests** — tests print nothing by default. Use
`blood test --show-output` (and `provide { std.sys.Stdio.Capture }` to assert on
output).

## Syntax and names

**`syntax_error: Blood uses @... attributes, not #[...]`** — write `@derive(...)`,
`@tag(...)`, `@skip(...)`, `@cli.Command(...)`, `@std.Json(...)`; never `#[...]`.

**`syntax_error` around braces / `/* */` / `;`** — Blood has no block comments (use
`//` or `///`), semicolons are optional (not required), and paths use dots, not `::`
(`std.sys.Clock.now()`, not `std::sys::Clock::now()`). Inside `if`/`while`/`for`/
`match` headers, wrap closures or calls that take braces in parentheses:
`if xs.any({ x => x > 0 }) { ... }`.

**`unbound_name`** — a typo or missing qualification. Standard library items usually
need their full path (`std.text.upper`, `std.sys.Fs`) unless they are `@prelude`
(`Vec`, `Option`, `Result`, `Map`, `Set`, `Ordering`, `Box`). Enum values need a
leading dot when the type is known (`.Some(x)`, `.None`) or the enum name
(`Option.Some(x)`); bare `Some(x)`/`None` are not expressions. `divide(1, 0)` inside a
function with multiple `fails` types needs `fail MathError.DivByZero` (qualified).

**`duplicate_definition`** — two definitions in one namespace share a name. The #1
cause in this course: **a test title equal to a function name** (`test "greet"` beside
`fn greet`). Rename the test to a sentence: `test "greet returns a greeting"`. Other
causes: defining the same helper twice, or copying a solution into the starter file
without removing the starter stubs.

**`untyped_literal`** — the compiler cannot tell which numeric type a literal is.
Fix: add a suffix (`0u64`, `1u8`, `2.0f64`), annotate the binding (`let n: u64 = 0`),
or type the array/argument:
- `let v: Vec<u64> = [1, 2, 3]`
- `assert largest([3u64, 9, 2]) == .Some(9)`
- inside interpolation with arithmetic: `"${1u64 + 2}"` (or use a typed variable)
- in a match/catch arm whose value type is still open: annotate the enclosing `let`.

**`dot_call: no method .x on str`** — string methods differ from other languages:
`std.text.upper(s)` (not `s.to_upper()`), `s.push(t)` (not `push_str`), `s.len()`
(with parentheses, not `s.len`). Ask the compiler: `blood map --sig 'std.text.*'`.

**`cannot find ... did you mean`** — check names: `std.num.parse_u64` (not
`std.parse_u64`), `std.sys.write_text` (not `std.fs.write_text`),
`std.sys.Stdio.write_out` (not `print`), `std.os.args()`.

**Strings: `cannot apply +`** — there is no `+` on `str`. Use a format string
(`"$a$b"`), `let out = ""; out.push(a); out.push(b)`, or `std.text.join(parts, sep)`.

## Ownership and borrowing

**`moved_read_param: cannot move out of read parameter`** — a plain parameter (`x: T`)
is a read borrow; you cannot return it as an owned value, store it, or move a
non-`Copy` field out. Fixes: change the parameter to `move x: T` (and pass `move` at
call sites), or call `.clone()` where you need an owned copy. In a method that
transforms its receiver and returns a new value, either take `move` or build a new
value.

**`convention_mismatch`** — the call site and the signature disagree about `mut`/`move`/
read. Examples:
- Callee has `fn f(mut x: ...)`, caller wrote `f(x)` → write `f(mut x)`.
- Callee has `fn f(x: ...)`, caller wrote `f(move x)` (or `f(mut x)`) → drop the
  keyword.
- Callee has `fn f(move x: ...)`, caller wrote `f(x)` → write `f(move x)`.
The hint says which side to change. Dot calls (`xs.push(x)`, `c.increment()`) supply the
receiver convention automatically — don't add `mut`/`move` there.

**`cannot_mutate_immutable_borrow`** — you modified a plain parameter, a view, or a
`let`-captured value where only a borrow exists. Add `mut` to the parameter (and `mut`
at call sites), or use a local copy (`let copy = xs.clone()` then modify `copy` and
return it).

**`use_after_move`** — a value was passed with `move` (or consumed by `for x in move xs`,
`Vec.push`, etc.) and then used again. Either don't move it (borrow instead), move it
later when you're done, or `.clone()` before the move if you truly need both.

**`live_view`** — you changed a value while a view into it is still live (used later).
Example:

```blood
let first = xs[0]      // view into xs
xs.push(99)            // mutates xs while first is live
assert first == 1      // first is used here -> live_view
```

Fix: use `first` before mutating (or clone it: `let first = xs[0].clone()`), or finish
mutating before creating views.

**`move_from_index` / "cannot move out of index"** — `xs[i]` gives a view, not an owned
element. To own the value: `.clone()` it, or remove it with `xs.remove(i)` / `xs.pop()`
(they return the owned element, failing `std.NotFound` if absent/empty). To replace,
use `std.Vec.replace(mut xs, i, value)` or `std.mem.take` on a local.

**`view_escapes`** — a function tried to return a view of a local variable or of data
it does not borrow. Return an owned value instead (`.clone()`, `std.text.upper(...)`,
build a new `str`), or borrow a `str` parameter with `-> view str`.

**`invalid_copy: field ... holds text, which never copies`** — you put `Copy` on a
struct/enum with a `str` or `Vec` field. Remove `Copy` from that `@derive(...)`. The
type is still cloneable with `.clone()` (clone is automatic; you cannot and must not
write `@derive(Clone)` or `impl std.Clone`).

**`linear_not_consumed`** — a linear value (file descriptor, `Task`, `Shared<T>`, ...)
went out of scope unused. Consume it explicitly (join/cancel a task, close the fd via
the API/defer). When you see this with a task, call `task.join_ok()`, `task.join()`, or
`task.cancel()`.

## Errors, options, failures

**`unhandled_failure: X raises E, which is not handled here`** — you called a fallible
function without `?`, `??`, `try/catch`, or declaring `fails { E }`. Fixes: add `?` and
add `E` to your function's `fails` row, handle with `?? fallback`, or wrap in
`try { ... } catch { ... }`. Inside a `test` block, `?` is always allowed (the test
fails if it fails).

**`invalid_pattern_guard` or catch pattern errors** — catch arms must name the error
**type**, not a bare leading-dot variant: `MathError.DivByZero`, not `.DivByZero`.
Struct errors destructure: `TooBig { n }` or `TooBig { .. }`. Built-ins:
`std.Malformed { .. }`, `std.Overflow {}`, `std.NotFound {}`, `std.sys.IoError { .. }`,
`std.json.Bad { .. }`. Cover every error type the `try` block can raise, or end with
`_ => fallback` / `_ => ?`.

**`untyped_literal` in a catch arm / `fail` cannot infer the type** — when a function
lists several error types, qualify the failure: `fail MathError.DivByZero`, not
`fail .DivByZero`. The shorthand only works when there is exactly one type in `fails`.

**`unsupported_pattern: a float has no pattern`** — compare floats with `==`, `<`, etc.
or a guard, not in a pattern (`shape is .Circle { r: 2.0 }` is rejected; use
`shape is .Circle { r } && r == 2.0` or compare `==`).

**Calling a function without `?` in a test works, but the error seems swallowed** — it
isn't: in a test, an unhandled failure fails the test with that error. If a test
passes, it didn't fail.

## Effects, services, tests

**`service_wiring`** — the call needs a service the enclosing function does not hold.
Either add `needs { Service }` to the function's signature, or (at a root: `main` or a
test) wrap the call in `provide { Layer } { ... }`. Common cases:
- printing/reading input in a helper → `needs { std.sys.Stdio }`;
- file functions in a helper → `needs { std.sys.Fs }`;
- calling a task-using helper from `main` → wrap in
  `provide { std.tasks.PoolTasks } { ... }`;
- in tests, use `provide { std.sys.MemFs }` / `Clock.Fixed` / `Clock.Test` /
  `Env.Test` / `Stdio.Capture` / `Tasks.Deterministic`.

**`missing_provider`** — a layer needed another service that the same `provide` didn't
include (common with composed layers). Add the dependency to the `provide` list or
supply it at an outer root.

**Test reads the real file system / real time unexpectedly** — tests do not
automatically get live host layers; if you did not wrap with `provide`, the call
usually fails `service_wiring`. Make sure you provide `MemFs` / `Clock.Test` etc.
inside the test that calls the function.

**`std.sys.IoError` instead of a fallback** — `??` handles failures; if you didn't use
it (or a `catch`), the failure propagates. In tests, add `?` or handle it.

**Printed output assertions fail** — wrap the call in
`provide { std.sys.Stdio.Capture } { ... }` and read
`std.sys.Stdio.Capture.stdout_text()?` *inside the same provide block* (after the
calls, before it ends). Each `provide` block starts fresh capture buffers; output from
earlier blocks is not visible later.

## Runtime traps

A trap aborts the test/program (`blood trap: <code>` in tests; exit 101 in built
binaries). Common traps:

| Trap | Cause | Fix |
|------|-------|-----|
| `integer_overflow` | `+ - *`, unary `-`, shift out of range on checked math | Handle bounds (`checked_add`), or use `wrapping_add` / `@overflow(wrap)` deliberately |
| `division_by_zero` | `/ 0` or `% 0` | Check the divisor first; return an error instead |
| `bounds_check` | `v[i]` or `s[a..b]` out of range | Use `get_view`/`get_cloned` (Option) or check `i < v.len()` |
| `utf8_boundary` | slicing a `str` in the middle of a character | Use `.chars()` or `std.text.is_char_boundary` |
| `requires_violation` | a `requires` contract failed at call time | Fix the caller/argument or handle the condition before calling |
| `ensures_violation` | the function returned a value violating its `ensures` | Fix the function body |
| `assertion_failed` | an `assert` was false | Fix the logic (the test prints the two values) |
| `step_budget_exceeded` / similar | a loop exceeded a test/compiler budget | Check for an infinite loop or huge input |

Use `assert` only for things that should always be true; use `Option`/`fails` for
expected error conditions.

## Tests and verification

**A test fails with `"" != "Hello, Ada!"`** — that is your stub returning the
placeholder. Implement the function body. The message shows *actual* on the left,
*expected* on the right.

**A seeded/property test fails only for some seeds** — great, you found a bug.
`blood test -k <name>` reruns it; use `dbg(...)` inside, or `--show-output`, to inspect
values. The runner may print a `--replay` command for the exact failing case. Fix the
function, not the property, unless the property is genuinely wrong (e.g. it uses
unbounded random values that overflow; constrain with `t.pick(n)`).

**A starter file fails `blood check` before I edit it** — it shouldn't; the course's
`./course.sh verify` checks that every starter compiles. If you broke a signature or
deleted a closing brace while editing, the error points to your edit. Compare with
`./course.sh solution <target>`.

**A solution file differs from mine but tests pass** — fine! There are many correct
ways to write most functions; the tests specify behavior, not implementation.

## CLI and JSON

**Subcommand not recognized** — `std.os.args()` starts at the **first user argument**
(there is no program name at index 0). For a struct command, flags/positionals start
at index 0; for an enum command, the first token is the subcommand name (`add`, `list`,
`summary`). Run `--help` to see what the parser expects.

**`-n` / `--times` differences** — `short: "n"` creates `-n`; the long option is the
field name (`--times`), unless you set `long: "..."`. A `bool` field is automatically a
flag and needs no value (`--uppercase`). `default: "1"` supplies the value when the
option is omitted. Positional fields use `positional: true` and are filled in
declaration order.

**`cli.parse` failure** — catch it and call `cli.report(e)` to get a human message and
an exit code:

```blood
let args = try { cli.parse<Args>(std.os.args())? } catch { e => return cli.report(e) }
```

**`std.json.decode<T>` fails `std.json.Bad`** — check for invalid JSON, a missing
required field (fields without defaults are required), a type mismatch (number vs
string), or an enum variant name spelled differently. Remember unit variants encode as
plain strings (`"Open"`) and payload variants as objects keyed by the variant name
(`{"Failed":{"code":3}}`). Use `?` and let the error tell you which field failed; or
print the text with `dbg`.

**I changed a field name and old JSON no longer loads** — use
`@std.Json(rename: "old_name")` on the field, or delete the old data file.

## When you are still stuck

1. Re-read the compiler's full message and hint.
2. Copy the failing function and a minimal test into a scratch package
   (`blood new scratch`), remove everything unrelated, and iterate there.
3. Look up the exact signature: `blood map --sig 'std.Vec.*'`,
   `blood show --docs <symbol>`.
4. Read the matching lesson again — especially Modules 08 (errors), 09 (ownership),
   13 (services) — or `blood guide <topic>`.
5. Print the solution: `./course.sh solution <target>` and compare it line by line.
   Then rewrite it yourself from memory; that is where the learning sticks.
