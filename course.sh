#!/usr/bin/env bash
# Course helper for Blood From Zero.
# Usage: ./course.sh <command> [target] [extra args...]
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export PATH="$HOME/.blood/bin:$PATH"

usage() {
    cat <<'EOF'
Blood From Zero — course helper

Commands:
  list                 List modules and projects
  test <target> [...]  Run `blood test` in a module/project (extra args go to blood)
  run <target> [...]   Run the module/project's program (extra args go to the program)
  check <target>       Typecheck a module/project
  solution <target>    Print the reference solution's main.blood
  verify               Check every starter compiles and every solution passes its tests
  help                 Show this help

<target> for modules is a number (3 or 03) or the folder name; projects are
addressed by their full folder name (e.g. 01-word-report).

Examples:
  ./course.sh test 3                     run module 03's tests
  ./course.sh test 13 -k clock           run only tests whose name contains "clock"
  ./course.sh test 01-word-report        run project 01's tests
  ./course.sh run 1                      run module 01's program
  ./course.sh run 14 -- -n 3 hello       pass arguments to module 14's program
  ./course.sh solution 9                 print module 09's reference solution
EOF
}

die() { echo "error: $*" >&2; exit 1; }

resolve_target() {
    local query="$1"
    local matches=()
    local dir name

    # 1. Exact folder name wins across modules and projects.
    for dir in "$ROOT"/modules/*/ "$ROOT"/projects/*/; do
        [ -d "$dir" ] || continue
        name="$(basename "${dir%/}")"
        if [ "$name" = "$query" ]; then
            matches+=("${dir%/}")
        fi
    done
    if [ "${#matches[@]}" -eq 1 ]; then
        printf '%s\n' "${matches[0]}"
        return
    fi

    # 2. A number selects a module: 3, 03, or 003 -> modules/03-*.
    if [[ "$query" =~ ^[0-9]+$ ]]; then
        local num
        num="$(printf '%02d' "$((10#$query))")"
        for dir in "$ROOT"/modules/"$num"-*/; do
            [ -d "$dir" ] && matches+=("${dir%/}")
        done
    fi

    # 3. Otherwise treat the query as a name prefix.
    if [ "${#matches[@]}" -eq 0 ]; then
        for dir in "$ROOT"/modules/*/ "$ROOT"/projects/*/; do
            [ -d "$dir" ] || continue
            name="$(basename "${dir%/}")"
            if [[ "$name" == "$query"-* ]]; then
                matches+=("${dir%/}")
            fi
        done
    fi

    if [ "${#matches[@]}" -eq 0 ]; then
        die "no module or project matches '$query' (try ./course.sh list)"
    fi
    if [ "${#matches[@]}" -gt 1 ]; then
        die "'$query' matches more than one target: ${matches[*]}"
    fi
    printf '%s\n' "${matches[0]}"
}

solution_dir_for() {
    local dir="$1"
    local base
    base="$(basename "$dir")"
    local sol="$ROOT/solutions/$base"
    [ -d "$sol" ] || die "no solution found for $base (expected $sol)"
    printf '%s\n' "$sol"
}

cmd="${1:-help}"
shift || true

case "$cmd" in
    help|-h|--help)
        usage
        ;;
    list)
        echo "Modules:"
        for dir in "$ROOT"/modules/*/; do
            [ -d "$dir" ] || continue
            printf '  %s\n' "$(basename "${dir%/}")"
        done
        echo
        echo "Projects:"
        for dir in "$ROOT"/projects/*/; do
            [ -d "$dir" ] || continue
            printf '  %s\n' "$(basename "${dir%/}")"
        done
        ;;
    test)
        [ $# -ge 1 ] || die "usage: ./course.sh test <target> [blood args...]"
        target="$(resolve_target "$1")"; shift
        cd "$target"
        exec blood test "$@"
        ;;
    run)
        [ $# -ge 1 ] || die "usage: ./course.sh run <target> [program args...]"
        target="$(resolve_target "$1")"; shift
        # Allow an optional `--` separator before program arguments.
        if [ $# -gt 0 ] && [ "$1" = "--" ]; then
            shift
        fi
        cd "$target"
        if [ $# -gt 0 ]; then
            exec blood run -- "$@"
        else
            exec blood run
        fi
        ;;
    check)
        [ $# -eq 1 ] || die "usage: ./course.sh check <target>"
        target="$(resolve_target "$1")"
        cd "$target"
        exec blood check
        ;;
    solution)
        [ $# -eq 1 ] || die "usage: ./course.sh solution <target>"
        target="$(resolve_target "$1")"
        sol="$(solution_dir_for "$target")"
        for f in "$sol"/*.blood; do
            [ -f "$f" ] || continue
            echo "// Reference solution: ${f#"$ROOT"/}"
            echo
            cat "$f"
            echo
        done
        ;;
    verify)
        export PATH="$HOME/.blood/bin:$PATH"
        command -v blood >/dev/null 2>&1 || die "blood is not on PATH (install it first; see README.md)"
        failures=0

        echo "== Starters: blood check =="
        for dir in "$ROOT"/modules/*/ "$ROOT"/projects/*/; do
            [ -d "$dir" ] || continue
            name="$(basename "${dir%/}")"
            if (cd "$dir" && blood check >/dev/null 2>&1); then
                echo "  ok    $name (starter compiles)"
            else
                echo "  FAIL  $name (starter does not compile)"
                (cd "$dir" && blood check 2>&1 | tail -20) || true
                failures=$((failures + 1))
            fi
        done

        echo
        echo "== Solutions: blood check + blood test =="
        for dir in "$ROOT"/solutions/*/; do
            [ -d "$dir" ] || continue
            name="$(basename "${dir%/}")"
            if (cd "$dir" && blood check >/dev/null 2>&1 && blood test >/dev/null 2>&1); then
                echo "  ok    $name (solution passes)"
            else
                echo "  FAIL  $name (solution failed)"
                (cd "$dir" && blood test 2>&1 | tail -30) || true
                failures=$((failures + 1))
            fi
        done

        echo
        if [ "$failures" -eq 0 ]; then
            echo "All course checks passed."
        else
            echo "$failures check(s) failed."
            exit 1
        fi
        ;;
    *)
        usage
        exit 2
        ;;
esac
