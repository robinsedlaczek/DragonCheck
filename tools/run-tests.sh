#!/bin/sh
# Runs the automated tests (headless, without touching the player's save file).
#   tools/run-tests.sh            all tests
#   tools/run-tests.sh treat      only test files whose name contains "treat"
# Exit code 0 = everything passed, 1 = failures.
DIR="$(dirname "$0")"
LOG="$(mktemp)"
# Refresh the class cache (needed after adding scripts with class_name).
"$DIR/godot.sh" --headless --import >/dev/null 2>&1
ARG="--test"
[ -n "$1" ] && ARG="--test=$1"
"$DIR/godot.sh" --headless -- "$ARG" >"$LOG" 2>&1
CODE=$?
cat "$LOG"
# Messages about font and texture objects leaked at exit are harmless.
if grep -E "SCRIPT ERROR|Parse Error|Parser Error|ERROR: " "$LOG" | grep -q -v "leaked at exit"; then
	echo "ERROR: the output contains script or engine errors (see above)."
	CODE=1
fi
rm -f "$LOG"
if [ "$CODE" -eq 0 ]; then echo "ALL TESTS PASSED"; else echo "TESTS FAILED"; fi
exit $CODE
