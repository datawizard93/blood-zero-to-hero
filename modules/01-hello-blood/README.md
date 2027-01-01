# 01 — Hello, Blood

**Goal:** run your first Blood program, understand what a package is, and write your first functions and tests.
**Time:** ~30 minutes · [Course home](../../README.md) · [Next →](../02-values-and-types/README.md)

## What you'll learn

- What Blood is and what its basic building blocks look like
- The anatomy of a Blood package: `package.blood`, `namespace`, functions, `main`
- Writing and running `test` blocks
- String interpolation and building a string with `.push(...)`
- The commands `blood check`, `blood test`, and `blood run`

## 1. What is Blood?

Blood is a compiled, general-purpose programming language. Source files end in `.blood`.
The compiler turns them into a native executable (or WebAssembly) using LLVM. It is
memory-safe without a garbage collector: the compiler checks who owns each value, and
we will learn that properly in Module 09.

Blood's syntax will feel familiar if you have seen Python, Go, or Rust:

- `fn` introduces a function, `let` introduces a variable.
- Blocks use `{ }`, comments start with `//`.
- There are no semicolons (optional at most), and no `import` statements.
- The last expression of a function is its return value.

## 2. Your first program

Open [`main.blood`](main.blood). At the bottom you will find a `pub fn main()`.
Here is the smallest useful Blood program:

```blood
namespace hello

pub fn main() needs { std.sys.Stdio } {
    std.sys.Stdio.write_out("Hello, world!\n") ?? ()
}
```

Let's unpack every piece:

- `namespace hello` puts the definitions in this file into a namespace called `hello`.
  Every `.blood` file starts with (or contains) a namespace. There are no imports: to
  use something from another package you write its full path, like
  `std.sys.Stdio.write_out`.
- `pub fn main()` is the entry point of the program. `pub` means other packages may use it.
- `needs { std.sys.Stdio }` declares that this function uses the **standard I/O
  service**. Blood makes side effects visible in signatures. We'll cover services in
  Module 13; for now, any function that prints needs this.
- `std.sys.Stdio.write_out(...)` writes bytes to standard output. It can fail with an
  I/O error. The `?? ()` means "if it fails, use the empty value `()` and carry on".
  In Module 08 you will learn the cleaner `?` operator for propagating failures.
- `"Hello, world!\n"` is a string. `\n` is a newline.

## 3. Functions and strings

A function takes parameters with types and gives back a result:

```blood
pub fn greet(name: str) -> str {
    "Hello, $name!"
}
```

- `name: str` means "the parameter `name` has type `str`" (text).
- `-> str` is the return type.
- `"Hello, $name!"` interpolates the variable `name` into the string. Use
  `${expression}` when the hole is not a plain variable name:
  `"one plus one is ${1u64 + 1u64}"`.

Strings can also be changed in place. `let` creates a variable, and its value can be
updated without extra keywords:

```blood
let out = "Hello"
out.push(", world")
out.push("!")
// out is now "Hello, world!"
out
```

The last line (`out`) is the function's return value. In Blood, an `if`/`match` or a
plain expression at the end of a block is returned automatically; no `return` keyword is
needed. You can still write `return value` for early exits.

## 4. Tests

Blood has tests built into the language. A test is a block with a name and `assert`s:

```blood
test "greet returns a friendly greeting" {
    assert greet("Ada") == "Hello, Ada!"
}
```

- Tests live right next to the code (or in a sibling `*_tests.blood` file).
- `assert condition` checks that the condition is true. If not, the test fails and shows
  the two values that differed.
- Test titles share the namespace with functions! Never give a test the same name as a
  function — write `test "greet returns ..."` rather than `test "greet"` if a function
  is called `greet`.

## 5. Packages and commands

The folder you are in is a package. Its manifest is [`package.blood`](package.blood):

```
Package {
    name: "course_01_hello"
    version: "0.1.0"
    toolchain: "0.0.29"
    entry: "m01.main"
}
```

- `name` is the package name.
- `entry` names the function that `blood run` starts.
- `toolchain` pins the Blood version this course was tested with.

From this folder you can run:

| Command | What it does |
|---------|--------------|
| `blood check` | typechecks and checks ownership; no tests run |
| `blood test` | runs every `test` block, with neat diffs for failures |
| `blood run` | builds and runs the program (here `m01.main`) |
| `blood lint` | optional style/soundness suggestions |

Or use the course helper from the repository root:

```sh
./course.sh test 1      # run module 01 tests
./course.sh run 1       # run module 01 program
./course.sh solution 1  # print the reference solution
```

## 6. Your exercises

Open [`main.blood`](main.blood) and fill in the `// TODO` bodies:

| # | Function | What it should do |
|---|----------|-------------------|
| 1 | `greet(name: str) -> str` | Return `"Hello, <name>!"` for example `greet("Ada") == "Hello, Ada!"` |
| 2 | `excited(name: str) -> str` | Return `greet(name)` with two more exclamation marks pushed on the end, so `excited("Ada") == "Hello, Ada!!!"` |
| 3 | `main()` | Print `greet("world")` followed by a newline. Run it with `./course.sh run 1` to check by eye. |

The tests are already written at the bottom of `main.blood`. Run them:

```sh
./course.sh test 1
```

They fail at first — that is expected. Keep editing until you see all tests pass.

### Hints

- Exercise 1: `"Hello, $name!"`.
- Exercise 2: `let out = greet(name)`, then `out.push("!!")`, then return `out`.
- Exercise 3: replace the placeholder with
  `std.sys.Stdio.write_out("${greet("world")}\n")?`. The `?` sends a write error back
  to whoever called `main`; the signature already says `fails { std.sys.IoError }`.

## Stretch goals

- Change `main` to greet your own name instead of `"world"`.
- Add a test for `excited("world")`.
- Print two lines from `main` (you will need two `write_out` calls).

## Key takeaways

- A Blood program is a package: `package.blood` + one or more `.blood` files with a
  `namespace`.
- `fn name(param: Type) -> ReturnType { ... }`; the last expression is returned.
- `test "description" { assert ... }` blocks are compiled and run by `blood test`.
- `"$variable"` and `"${expression}"` build strings; `s.push(...)` appends to a string.
- Side effects such as printing are declared with `needs { ... }`; failures with
  `fails { ... }`.
