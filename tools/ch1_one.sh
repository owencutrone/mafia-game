#!/bin/bash
# One Chapter 1 hand-play in a throwaway copy with the action log. Usage: GODOT=... tools/ch1_one.sh force|finesse|heart [seconds]
SRC=$(cd "$(dirname "$0")/.." && pwd); W=$(mktemp -d); cp -r "$SRC"/. "$W"/; rm -rf "$W/.git"; cd "$W"
export XDG_DATA_HOME=$W/xdg STYLE=${1:-force} BOT_VERBOSE=1
$GODOT --headless --import >/dev/null 2>&1
sed -i "s|^\[autoload\]|[autoload]\n\nDriver=\"*res://tests/test_bot_perro_ch1.gd\"|" project.godot
timeout ${2:-300} $GODOT --headless 2>&1
rm -rf "$W"
