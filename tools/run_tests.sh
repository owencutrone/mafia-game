#!/bin/bash
# Runs every tests/test_*.gd headless, in parallel, each in its own throwaway copy of the project.
# Usage: tools/run_tests.sh [pattern]   e.g. "bot_*" for the playthrough bots (skipped by default: they are slow)
# Env: GODOT=path to godot 4.3 (default "godot"), TEST_TIMEOUT=seconds per test (default 300),
#      JOBS=parallel tests (default: CPU count, max 4), VERBOSE=1 prints output of every test.
# Tests that extend SceneTree/MainLoop run with `-s`; the rest run as a Driver autoload (see README).
# A test passes when it exits 0, prints no FAIL line, no SCRIPT ERROR and no Parse Error.
# Tests listed in tests/KNOWN_FAILING are skipped. Exit code 0 only if everything else passed.
export GODOT=${GODOT:-godot}
export TEST_TIMEOUT=${TEST_TIMEOUT:-600}
export SRC=$(cd "$(dirname "$0")/.." && pwd)
export WORK=$(mktemp -d)
export RES=$WORK.results
mkdir -p "$RES"
cp -r "$SRC"/. "$WORK"/ && rm -rf "$WORK/.git"
(cd "$WORK" && $GODOT --headless --import >/dev/null 2>&1)

run_one() {
  n=$1
  if grep -qE "^$n( |$)" "$SRC/tests/KNOWN_FAILING" 2>/dev/null; then echo "SKIP $n" > "$RES/$n"; return; fi
  dir=$(mktemp -d); cp -r "$WORK"/. "$dir"/; cd "$dir"; export XDG_DATA_HOME="$dir/.xdg" XDG_CONFIG_HOME="$dir/.xdgc"  # own user:// per test, so saves do not clash
  start=$(date +%s)
  if grep -qE "^extends (SceneTree|MainLoop)" "tests/$n.gd"; then
    out=$(timeout $TEST_TIMEOUT $GODOT --headless -s "tests/$n.gd" 2>&1); code=$?
  else
    sed -i "s|^\[autoload\]|[autoload]\n\nDriver=\"*res://tests/$n.gd\"|" project.godot
    out=$(timeout $TEST_TIMEOUT $GODOT --headless 2>&1); code=$?
  fi
  secs=$(( $(date +%s) - start ))
  bad=$(echo "$out" | grep -E "^FAIL|^FAILED|SCRIPT ERROR|Parse Error" | head -12)
  if [ $code -eq 124 ]; then echo "FAIL $n (${secs}s) TIMEOUT after ${TEST_TIMEOUT}s" > "$RES/$n"; echo "$out" | tail -8 >> "$RES/$n"
  elif [ $code -ne 0 ] || [ -n "$bad" ]; then echo "FAIL $n (${secs}s) exit $code" > "$RES/$n"; echo "$bad" >> "$RES/$n"
  else echo "ok $n (${secs}s)" > "$RES/$n"; fi
  [ -n "$VERBOSE" ] && echo "$out"
  rm -rf "$dir"
}
export -f run_one

tests=()
for t in "$SRC"/tests/test_${1:-*}.gd; do
  n=$(basename "$t" .gd)
  if [ -z "$1" ] && [[ "$n" == test_bot_* ]]; then continue; fi
  tests+=("$n")
done
cores=$(nproc 2>/dev/null || echo 2); [ "$cores" -gt 4 ] && cores=4
printf '%s\n' "${tests[@]}" | xargs -P "${JOBS:-$cores}" -I{} bash -c 'run_one {}'

pass=0; fail=0; skip=0
for f in "$RES"/*; do
  l=$(head -1 "$f")
  case "$l" in
    ok*) pass=$((pass+1));;
    SKIP*) skip=$((skip+1)); echo "known failing (tests/KNOWN_FAILING): ${l#SKIP }";;
    *) fail=$((fail+1)); echo "=== $(cat "$f")";;
  esac
done
echo "---- $pass passed, $fail failed, $skip skipped (known failing), ${#tests[@]} total"
echo "slowest:"; cat "$RES"/* | grep -E '^(ok|FAIL)' | sed -E 's/^(ok|FAIL) (\S+) \(([0-9]+)s\).*/\3s \2/' | sort -rn | head -5
rm -rf "$WORK" "$RES"
[ $fail -eq 0 ]
