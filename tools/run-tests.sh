#!/bin/sh
# Fuehrt die automatischen Tests aus (ohne Bild, ohne den Spielstand anzufassen).
#   tools/run-tests.sh            alle Tests
#   tools/run-tests.sh treat      nur Testdateien, deren Name "treat" enthaelt
# Rueckgabe 0 = alles bestanden, 1 = Fehler.
DIR="$(dirname "$0")"
LOG="$(mktemp)"
# Klassenverzeichnis auffrischen (noetig nach neuen Skripten mit class_name).
"$DIR/godot.sh" --headless --import >/dev/null 2>&1
ARG="--test"
[ -n "$1" ] && ARG="--test=$1"
"$DIR/godot.sh" --headless -- "$ARG" >"$LOG" 2>&1
CODE=$?
cat "$LOG"
# Meldungen ueber nicht freigegebene Schrift- und Texturobjekte beim Beenden sind harmlos.
if grep -E "SCRIPT ERROR|Parse Error|Parser Error|ERROR: " "$LOG" | grep -q -v "leaked at exit"; then
	echo "FEHLER: In der Ausgabe stehen Skript- oder Enginefehler (siehe oben)."
	CODE=1
fi
rm -f "$LOG"
if [ "$CODE" -eq 0 ]; then echo "ALLE TESTS BESTANDEN"; else echo "TESTS FEHLGESCHLAGEN"; fi
exit $CODE
