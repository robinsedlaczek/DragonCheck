#!/bin/sh
# Misst die Bildrate mit Bild: jede Strecke allein und zu zweit, dazu die Drachenwiese.
#   tools/run-benchmark.sh                    alles, etwa 25 Minuten
#   tools/run-benchmark.sh pigeons            nur Szenen, deren Kennung "pigeons" enthaelt
#   tools/run-benchmark.sh "" --bench-quick   alles im Kurzlauf (10 s je Szene, etwa 10 Minuten)
# Waehrend des Laufs: Fenster im Vordergrund lassen, Bildschirm nicht sperren, Netzteil anschliessen.
# Esc bricht ab. Die Berichte landen in docs/tests/messungen/.
DIR="$(dirname "$0")"
# Klassenverzeichnis auffrischen (noetig nach neuen Skripten mit class_name).
"$DIR/godot.sh" --headless --import >/dev/null 2>&1
ARG="--bench"
[ -n "$1" ] && ARG="--bench=$1"
[ $# -gt 0 ] && shift
exec "$DIR/godot.sh" -- "$ARG" "$@"
