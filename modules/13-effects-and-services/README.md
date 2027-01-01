# 13 — Effects and Services

**Goal:** make side effects visible in types, swap real systems for fakes in tests,
and define your own services.
**Time:** ~60 minutes · [← Previous](../12-testing-and-verification/README.md) · [Course home](../../README.md) · [Next →](../14-files-cli-json/README.md)

## What you'll learn

- `needs { ... }` and the idea of a **service**
- `provide { ... }` to choose implementations at the root (tests, `main`)
- Standard services: `Clock`, `Env`, `Fs`, `Stdio`, and their test layers
- Writing your own `service` and `layer`s, including a default layer
- How compile-time wiring makes tests deterministic and fast

## 1. Effects in the signature

A function that only computes from its arguments is **pure**. A function that reads the
clock, reads a file, prints, uses the network, or generates randomness performs an
**effect**. In Blood, effects are declared in the function signature:

```blood
pub fn now_ns() -> u64 needs { std.sys.Clock } {
    std.sys.Clock.now()
}

pub fn save_text(path: str, text: str) needs { std.sys.Fs } fails { std.sys.IoError } {
    std.sys.write_text(path, text)?
}
```

- `needs { S }` means "this function requires the service `S`". It does not say *which
  implementation* of `S` — only that one must be supplied.
- `fails { E }` (Module 08) declares possible failures; a service operation can raise
  failures too.
- A function with neither is pure and can be called from anywhere.
- `needs` comes after the return type: `fn f() -> T needs { S } fails { E }`.
- Callers must also declare the service (or provide it at a root). This is checked:
  if `helper` needs `Clock`, a function calling `helper` needs `Clock` too unless it
  is a root that `provide`s it.

Knowing effects from the signature is useful on its own: you can tell at a glance
which functions touch the disk, the network, or the clock, and refactoring is safer.

## 2. `provide`: choosing the implementation

At the **root** of the program — `main` or a `test` block — you decide which
implementation each service gets with `provide`:

```blood
test "clock with Fixed layer" {
    provide { std.sys.Clock.Fixed } {
        assert now_ns() == 0
    }
}

test "clock with Test layer" {
    provide { std.sys.Clock.Test } {
        std.sys.Clock.Test.advance(std.time.millis(250))
        assert now_ns() == 250_000_000
    }
}
```

- `provide { Layer } { body }` is an expression/block. Inside it, calls resolve the
  service operations to that layer.
- The same code under test (`now_ns`, `elapsed_ms`) works with any layer. No mocks, no
  monkey-patching, no runtime lookup: the compiler wires the calls at compile time.
- A `test` or `main` may contain several `provide` blocks; each starts fresh state.
- A function that itself calls `provide` for a host service needs authority to do so
  (roots have it; libraries generally should declare `needs` and let the root decide).
- `provide` sorts dependencies and drops stateful layers in reverse order on exit.

A program's `main` can also rely on default layers for services it needs: writing
`pub fn main()` with `needs { std.sys.Stdio }` automatically gets the real standard
streams when it runs. Tests do **not** silently use real files or a real clock for
`Fs`/`Clock`/etc. — in tests you wire fakes with `provide`, which makes them fast,
isolated, and reproducible. To inspect printed output in a test, provide
`std.sys.Stdio.Capture`.

## 3. Standard services and their test layers

| Service | What it does | Real/default layer | Fake layers for tests |
|---------|--------------|--------------------|------------------------|
| `std.sys.Clock` | monotonic time (`now()`), wall clock, sleep | `Clock.Live` | `Clock.Fixed` (all zeros), `Clock.Test` (advance manually via `Clock.Test.advance(std.time.millis(...))`, `reading()`) |
| `std.sys.Fs` | read/write files, directories | `Fs` (host filesystem) | `MemFs` (in-memory filesystem, fresh per `provide`) |
| `std.sys.Env` | environment variables, command-line args | host env | `Env.Test` (`set(name, value)`, `var_count()`, ...) |
| `std.sys.Stdio` | stdin/stdout/stderr | `Stdio` (host) | `Stdio.Capture` (`stdin` feed, `stdout_text()`, ...), `Stdio.Null` |
| `std.sys.Random` | random bytes | host | `Random.Fixed` |
| `std.tasks.Tasks` | task scheduler | `PoolTasks` (threads) | `Tasks.Deterministic` (Module 15) |

Examples:

```blood
test "files with MemFs" {
    provide { std.sys.MemFs } {
        std.sys.write_text("/a.txt", "hello")?
        assert std.sys.Fs.read_text("/a.txt")? == "hello"
        // Nothing touches your real disk.
    }
}

test "environment" {
    provide { std.sys.Env.Test } {
        std.sys.Env.Test.set("API_KEY", "sekret")
        assert (std.sys.Env.var("API_KEY") ?? "") == "sekret"
    }
}

test "capture stdout" {
    provide { std.sys.Stdio.Capture } {
        std.sys.Stdio.write_out("hi\n")?
        assert std.sys.Stdio.Capture.stdout_text()? == "hi\n"
    }
}
```

Because each test supplies exactly the layers it needs, tests cannot accidentally
read real files, sleep, or depend on the current time. That is a big deal for
reliability.

### Handling absence vs failure

Service operations return plain values or declare failures. For example,
`std.sys.Fs.read_text(path)` fails with `std.sys.IoError` (file missing, permissions)
and `std.Malformed` (invalid UTF-8). You can handle them with `?`, `??`, `try`/`catch`
as in Module 08:

```blood
pub fn load_or(path: str, fallback: str) -> str needs { std.sys.Fs } {
    std.sys.Fs.read_text(path) ?? fallback
}
```

The function's `needs` row is still required — using `??` handles failures, not the
need for a filesystem.

## 4. Your own services

A `service` declares an interface; a `layer` implements it:

```blood
pub service Greeter default Greeter.Quiet {
    fn greet(name: str) -> str;
}

pub layer Greeter.Quiet: Greeter {
    fn greet(name: str) -> str { "hello, $name" }
}

pub layer Greeter.Loud: Greeter {
    fn greet(name: str) -> str { "HELLO, ${std.text.upper(name)}" }
}

pub fn welcome(name: str) -> str needs { Greeter } {
    Greeter.greet(name)
}
```

- `service Name { fn op(...) -> ...; }` lists the operations. Operations are called as
  `Greeter.greet(name)`.
- `layer Name.Impl: Name { ... }` implements each operation.
- `default Greeter.Quiet` names the layer used when a `main` (or a root) needs the
  service without `provide`; tests can still `provide` a different one.
- The implementation is chosen per root: `provide { Greeter.Quiet } { ... }` or
  `provide { Greeter.Loud } { ... }`.
- Service and layer names are `UpperCamel`; the implementation suffix names the
  behavior (`.Live`, `.Memory`, `.Quiet`, `.Loud`, ...).

This is dependency injection checked at compile time, with no container and no runtime
lookup. Functions ask for what they need; the root chooses the world they run in.

### Stateful and wrapping layers

A layer can carry state (numeric/`view`/`move` constructor parameters), read other
services through its own `needs`, and declare `fails`. Wrapping layers can override a
service's operations while forwarding the rest to the outer implementation:

```blood
layer S.Logged: S needs { S } {
    fn op(x: u64) -> u64 { ... }
    ..
}
```

You will not need wrapping layers for the exercises, but they are how middleware
(logging, auth, retries) is built for services like HTTP clients. `blood guide effects`
is the full reference.

## 5. `needs` in `main`

When you write a real program, its `main` lists the host services it needs, and Blood
supplies the real layers automatically:

```blood
pub fn main() -> u8 needs { std.sys.Env, std.sys.Fs, std.sys.Stdio } {
    let args = std.os.args()              // needs Env
    // ...
    0
}
```

You do not write `provide { std.sys.Host }` yourself for these standard services;
`Stdio`, `Fs`, `Env`, `Clock`, `Random`, etc. have default layers that `main` gets
automatically. Tests must be explicit; that is deliberate.

## 6. Your exercises

Open [`main.blood`](main.blood). The tests (with `provide` blocks) are already there.

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `now_ns() -> u64 needs { std.sys.Clock }` | Return the clock in nanoseconds |
| 2 | `elapsed_ms(start_ns: u64) -> u64 needs { std.sys.Clock }` | Milliseconds since `start_ns` |
| 3 | `api_key() -> str needs { std.sys.Env }` | Read `"API_KEY"`, or `"none"` when unset |
| 4 | `save_text(path: str, text: str) needs { std.sys.Fs } fails { std.sys.IoError }` | Write text to a file |
| 5 | `load_or(path: str, fallback: str) -> str needs { std.sys.Fs }` | Read text, or `fallback` on any failure |
| 6 | `Greeter.Quiet.greet(name) -> str` | `"hello, <name>"` |
| 7 | `Greeter.Loud.greet(name) -> str` | `"HELLO, <NAME>"` |
| 8 | `welcome(name: str) -> str needs { Greeter }` | Call `Greeter.greet(name)` |
| 9 | `welcome_twice(name: str) -> str needs { Greeter }` | Two greetings joined with `" / "` |

Run them with `./course.sh test 13`.

### Hints

- 1: `std.sys.Clock.now()`.
- 2: `(std.sys.Clock.now() - start_ns) / 1_000_000`.
- 3: `std.sys.Env.var("API_KEY") ?? "none"`.
- 4: `std.sys.write_text(path, text)?` (the signature already declares the failure).
- 5: `std.sys.Fs.read_text(path) ?? fallback`.
- 6: `"hello, $name"`.
- 7: `"HELLO, ${std.text.upper(name)}"`.
- 8: `Greeter.greet(name)`.
- 9: store two greetings in locals and format `"$a / $b"`.

## Stretch goals

- Add a `provide { std.sys.Clock.Test }` test that advances the clock by 2 seconds
  and checks `elapsed_ms` sees 2000. (There is already a similar test; add your own
  using `std.time.seconds(2)`.)
- Define a second custom service `Formatter { fn format(amount_cents: u64) -> str; }` with
  two layers — plain and with a `"USD "` prefix — and a function that uses it.
- Write a function that needs both `std.sys.Fs` and `std.sys.Clock` and test it under
  `provide { std.sys.MemFs, std.sys.Clock.Test }`.

## Key takeaways

- `needs { Service }` declares effects in signatures; `fails { Error }` declares failures.
- `provide { Layer } { ... }` selects implementations at roots (tests and `main`);
  nested providers compose; each `provide` starts fresh state.
- Standard services have real default layers and deterministic test layers (`MemFs`,
  `Clock.Fixed`/`Test`, `Env.Test`, `Stdio.Capture`, ...).
- Define your own `service` interfaces and `layer` implementations; a service can name
  a `default` layer.
- Functions request what they need; tests and `main` choose the world. Compile-time
  wiring means no runtime lookup and very testable code.
