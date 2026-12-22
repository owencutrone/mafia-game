#!/bin/bash
# Run one test (name without .gd) as a Driver autoload in a throwaway copy, under xvfb if there is no display.
# Usage: GODOT=... tools/run_one.sh test_bot_campaign
SRC=$(cd "$(dirname "$0")/.." && pwd); W=$(mktemp -d); cp -r "$SRC"/. "$W"/; rm -rf "$W/.git"; cd "$W"
$GODOT --headless --import >/dev/null 2>&1
sed -i "s|^\[autoload\]|[autoload]\n\nDriver=\"*res://tests/$1.gd\"|" project.godot
$GODOT --headless 2>&1
