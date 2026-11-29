#!/bin/sh
# Measures the frame rate with rendering: every track alone and in split screen, plus the dragon meadow.
#   tools/run-benchmark.sh                    everything, about 25 minutes
#   tools/run-benchmark.sh pigeons            only scenes whose id contains "pigeons"
#   tools/run-benchmark.sh "" --bench-quick   everything as a short run (10 s per scene, about 10 minutes)
# During the run: keep the window in the foreground, do not lock the screen, plug in the power supply.
# Esc aborts. The reports land in docs/tests/benchmarks/.
DIR="$(dirname "$0")"
# Refresh the class cache (needed after adding scripts with class_name).
"$DIR/godot.sh" --headless --import >/dev/null 2>&1
ARG="--bench"
[ -n "$1" ] && ARG="--bench=$1"
[ $# -gt 0 ] && shift
exec "$DIR/godot.sh" -- "$ARG" "$@"
