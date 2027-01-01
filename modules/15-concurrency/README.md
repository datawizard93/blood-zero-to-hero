# 15 — Structured Concurrency

**Goal:** run work concurrently without losing control of tasks, errors, or cancellation.
**Time:** ~45 minutes · [← Previous](../14-files-cli-json/README.md) · [Course home](../../README.md) · [Projects →](../../projects/01-word-report/README.md)

## What you'll learn

- The `std.tasks.Tasks` service and why concurrency is an effect
- `par_map` for data parallelism with deterministic order
- `all { ... }` to run several computations and combine their results
- `scope { fork { ... } }` and joining tasks
- `race_ok { ... }` to take the first success (and cancel the rest)
- Testing concurrency deterministically with `Tasks.Deterministic`

## 1. Concurrency is an effect

Running tasks uses a scheduler. Code that uses tasks declares it:

```blood
pub fn combined(a: u64, b: u64) -> u64 needs { std.tasks.Tasks } {
    let (x, y) = all {
        a * a,
        b * 2,
    }
    x + y
}
```

`needs { std.tasks.Tasks }` makes concurrency visible and lets the root choose how
tasks run:

- **In `main`**: wrap the calls that use tasks in `provide { std.tasks.PoolTasks } { ... }`.
  `PoolTasks` is the real multi-threaded scheduler (OS threads). `main` itself does not
  list `Tasks` in its own `needs` row; it provides the layer at the root.
- **In tests**: `provide { std.tasks.Tasks.Deterministic } { ... }` runs tasks inline
  on one thread, which makes results predictable and fast. With `--engine vm`, the
  deterministic scheduler uses fibers and virtual time, so sleeps and races are fully
  deterministic.

Tests in this course use `Tasks.Deterministic`. The helper functions still declare
`needs { std.tasks.Tasks }`, and the test provides the deterministic layer.

## 2. Structured concurrency in one sentence

> Every task you start lives inside a scope, and the scope does not finish until every
> task it started has finished, failed, or been cancelled.

You never detach a task and hope it cleans up. `all`, `race_ok`, `scope`, and friends
are all **structured**: they join (wait for) their child tasks before returning, even
on failure. Cancellation is cooperative and automatically propagated; when a scope
exits early because one arm failed, the other arms are cancelled and joined before the
error leaves the scope.

This gives you the same guarantees as `try`/`catch` for control flow, but for
concurrency: no orphaned tasks still touching resources after the function returned.

## 3. `all`: run several computations and combine

```blood
let (sum, bonus) = all {
    xs.fold(0) { acc, x => acc + x },
    100u64,
}
let total = sum + bonus
```

- Each arm is a block `{ ... }`. Arms run concurrently where the scheduler allows.
- The result is a tuple of each arm's value, in source order.
- If one arm fails (the closure has a `fails` row), the others are cancelled and joined
  and the failure propagates. `all` is for arms that can fail with the same error type.
- All arms must produce a value; there is no tuple of length 0/1.

In a test with `Tasks.Deterministic` the arms still produce the same answer; the
scheduler decides how they interleave.

## 4. Parallel map

`std.tasks.par_map(items, f)` applies a closure to every item, potentially in
parallel, and returns a `Vec` in the **same order** as the input:

```blood
pub fn doubled_sum(xs: Vec<u64>) -> u64 needs { std.tasks.Tasks } {
    let doubled = std.tasks.par_map(xs, { x => x * 2 })
    doubled.fold(0) { acc, x => acc + x }
}
```

- `par_map` preserves order, so the result is the same as `xs.map` regardless of
  scheduling.
- Use it for CPU-heavy pure work over a collection (hashing, image processing,
  parsing); do not use it for tiny bodies where scheduling costs more than the work.
- There are also `par_for(items, f)` (run a closure for each item, no results),
  `par_map_dynamic` (chunked work-stealing), and `par_for_chunks_mut` (disjoint mutable
  slices) in `std.tasks`; see `blood guide concurrency`.

The closure passed to `par_map` runs in parallel on `PoolTasks` threads, so it may only
capture values that are safe to share (`Shareable`) or plain copyable values; the
compiler rejects capturing non-shareable locals in parallel callbacks. Keeping
parallel closures self-contained is good style anyway.

## 5. `scope` and `fork`: explicit tasks

For finer control, start a task with `fork` inside a `scope`:

```blood
pub fn forked_add(a: u64, b: u64) -> u64 needs { std.tasks.Tasks } {
    scope {
        let task = fork { a + b }
        task.join_ok()
    }
}
```

- `fork { expr }` starts a task and returns a **linear** `Task<T, E>` handle. Linear
  means you must consume it: join it, cancel it, or let the enclosing scope join it.
  Dropping a task without handling it is a compile error.
- `task.join_ok()` waits for the task and returns its value for a task that cannot
  fail. For a fallible task, `task.join()` returns a `Result` (or use `?` inside a
  `try`/`catch` at the call site).
- `task.cancel()` requests cancellation and joins the task, so it is safe to release a
  task you no longer need.
- `scope { ... }` introduces the internal scope for the tasks. You can also write
  `scope(max_concurrency = 4) { ... }` to limit how many of its tasks run at once
  (the limit is a plain integer literal; queued tasks wait for a slot).
- Values returned from a fork must be `Portable` (plain data / owned values). Captures
  are limited: copyable values are snapshotted; non-copy values can be shared only
  through `Shared<T>`, channels, or borrows the scheduler can prove safe. For most
  programs, `all` and `par_map` are easier than manual `fork`/`join`.

Use `fork` when you want to start a long-running child and do work on the calling
thread before joining it. Use `all`/`race_ok` when you just want outcomes combined.

## 6. Racing: first result wins

`race_ok { ... }` runs all arms and returns the **first success**. If an arm fails,
the others continue; if every arm fails, the first error in source order is raised.
When a winner is chosen, the remaining arms are cancelled and joined before `race_ok`
returns.

```blood
@derive(Copy, Show)
pub struct FetchError { code: u64 }

pub fn race_to_success() -> u64 needs { std.tasks.Tasks } fails { FetchError } {
    race_ok {
        { fail FetchError { code: 1 } },
        { 42 },
    }
}
```

- Every arm must have the same result type and the same failure type.
- `race { ... }` is different: it returns the **first result or failure** (whichever
  finishes first), cancelling the rest. Use `race_ok` when you want "first successful
  response" (for example, querying replicas) and `race` when any outcome decides the
  answer.
- `race_ok` is perfect for hedged requests: fire the same request at several servers
  and take the quickest success.

## 7. Timeouts and cancellation

`with_timeout(d) { ... }` runs a block with a deadline. If the block has not finished in
time, its task is cancelled and joined, and `with_timeout` fails with
`std.tasks.Timeout`:

```blood
let value = try {
    with_timeout(std.time.millis(100)) {
        slow_work()?
    }?
} catch {
    std.tasks.Timeout { .. } => default_value,
    ...
}
```

`scope_token()` returns a `CancelToken` you can share inside the scope and cancel
cooperatively; blocking operations (sleep, channel waits, syscalls) wake up and stop.
Most application timeouts can be written with `with_timeout`, so reach for it before
manual tokens.

Sleeping inside a task uses `std.tasks.sleep(std.time.millis(40))` (needs `Tasks`,
fails `std.tasks.Cancelled` because a cancelled task's sleep returns early). In tests
under `Tasks.Deterministic` + `--engine vm`, sleeps advance virtual time and a 40 ms
sleep costs no real time.

## 8. Testing concurrency

Provide the deterministic scheduler:

```blood
test "all joins every arm" {
    provide { std.tasks.Tasks.Deterministic } {
        assert combined(3, 5) == 19
    }
}
```

- Under the default `blood test` engine, `Tasks.Deterministic` runs each arm inline;
  results are deterministic and fast. Timing races (which arm sleeps less) are not
  meaningful in this mode.
- To test timing-dependent code, run `blood test --engine vm` (the tests in this module
  are written so they do not depend on timing, so both engines pass).
- Never rely on `sleep` durations in assertions under the native engine; make ordering
  explicit with `all`/`race_ok` structure or use the VM.

## 9. Your exercises

Open [`main.blood`](main.blood). Implement the five functions; tests use
`Tasks.Deterministic`.

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `doubled_sum(xs: Vec<u64>) -> u64 needs { Tasks }` | Double all numbers via `std.tasks.par_map`, sum the results |
| 2 | `combined(a, b) -> u64 needs { Tasks }` | `all { a * a, b * 2 }`, then add the two values |
| 3 | `forked_add(a, b) -> u64 needs { Tasks }` | In `scope`, `fork { a + b }`, then `join_ok()` |
| 4 | `race_to_success() -> u64 needs { Tasks } fails { FetchError }` | `race_ok` with one failing arm and one arm returning 42 |
| 5 | `race_all_fail() -> u64 needs { Tasks } fails { FetchError }` | `race_ok` with failures 7 and 9; the first error (7) is raised |

Run the tests with `./course.sh test 15`.

### Hints

- 1: `let doubled = std.tasks.par_map(xs, { x => x * 2 })`, then
  `doubled.fold(0) { acc, x => acc + x }`.
- 2: `let (x, y) = all { a * a, b * 2 }; x + y`.
- 3: `scope { let task = fork { a + b }; task.join_ok() }`.
- 4: `race_ok { { fail FetchError { code: 1 } }, { 42 } }`.
- 5: `race_ok { { fail FetchError { code: 7 } }, { fail FetchError { code: 9 } } }`.

## Stretch goals

- Run `blood test --engine vm` in this module and confirm all tests still pass.
- Add `pub fn max_parallel(xs: Vec<u64>) -> u64 needs { Tasks }` using
  `par_map` and `std.num.max` in a fold.
- Write a test using `with_timeout` and `std.tasks.sleep`; run it with `--engine vm`.
  If the timeout fires, the result should be the fallback value.
- Read `blood guide concurrency` for channels, mutexes, `Shared<T>`, and atomics.

## Key takeaways

- Concurrency is an effect: helpers declare `needs { std.tasks.Tasks }`; roots choose
  the scheduler. Tests provide `std.tasks.Tasks.Deterministic`; `main` uses `PoolTasks`.
- Structured concurrency: `all`, `race_ok`, `race`, `scope`/`fork`, and `with_timeout`
  always join their tasks before returning, cancelling siblings when needed.
- `par_map` gives ordered data parallelism; `all` combines typed results; `race_ok`
  takes the first success; `race` takes the first outcome.
- Tasks are linear: join or cancel them; `join_ok()` for infallible tasks.
- Deterministic tests avoid flakiness; use `--engine vm` for timing and virtual time.
