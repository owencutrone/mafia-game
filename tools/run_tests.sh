#!/bin/bash
# Runs every tests/test_*.gd headless in a throwaway copy of the project.
# Usage: tools/run_tests.sh [pattern]   e.g. "bot_*" for the playthrough bots (skipped by default: they are slow)
# GODOT=path to the godot binary (default "godot"), TEST_TIMEOUT=seconds per test (default 300).
# Tests that extend SceneTree/MainLoop run with `-s`; the rest run as a Driver autoload (see README).
# A test passes when it exits 0, prints no FAIL line, no SCRIPT ERROR and no Parse Error.
GODOT=${GODOT:-godot}
SRC=$(cd "$(dirname "$0")/.." && pwd)
WORK=$(mktemp -d)
cp -r "$SRC"/. "$WORK"/ && rm -rf "$WORK/.git"
cd "$WORK" && $GODOT --headless --import >/dev/null 2>&1
fail=0
for t in "$SRC"/tests/test_${1:-*}.gd; do
  n=$(basename "$t" .gd)
  if [ -z "$1" ] && [[ "$n" == test_bot_* ]]; then continue; fi
  if grep -qE "^extends (SceneTree|MainLoop)" "$t"; then
    out=$(timeout ${TEST_TIMEOUT:-300} $GODOT --headless -s "tests/$n.gd" 2>&1); code=$?
  else
    cp project.godot project.bak
    sed -i "s|^\[autoload\]|[autoload]\n\nDriver=\"*res://tests/$n.gd\"|" project.godot
    out=$(timeout ${TEST_TIMEOUT:-300} $GODOT --headless 2>&1); code=$?
    cp project.bak project.godot
  fi
  if grep -qE "^$n( |$)" tests/KNOWN_FAILING 2>/dev/null; then echo "known failing (see tests/KNOWN_FAILING): $n"; continue; fi
  bad=$(echo "$out" | grep -E "^FAIL|^FAILED|SCRIPT ERROR|Parse Error" | head -12)
  if [ $code -ne 0 ] || [ -n "$bad" ]; then
    echo "=== FAILED: $n (exit $code)"; echo "$bad"; fail=1
  else echo "ok: $n"; fi
done
exit $fail
