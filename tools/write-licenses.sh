#!/bin/sh
# Writes THIRD-PARTY-LICENSES.txt: the license texts of the engine and of everything built into
# it (asked from the engine itself) and the credit for the recorded instruments.
# Run it again after changing the engine version or adding a component from others.
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd -W 2>/dev/null || pwd)"
"$DIR/godot.sh" --headless --script "$ROOT/tools/dump_licenses.gd" -- "$ROOT/THIRD-PARTY-LICENSES.txt" | grep "License texts written"
