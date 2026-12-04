#!/bin/sh
# Builds the Windows EXE (build/windows/DragonCheck.exe) and puts the license texts next to it:
# whoever gets the EXE has to get THIRD-PARTY-LICENSES.txt too.
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
mkdir -p "$ROOT/build/windows"
"$DIR/godot.sh" --headless --export-release "Windows Desktop" 2>&1 | grep -iE "^ERROR|error:"
cp "$ROOT/THIRD-PARTY-LICENSES.txt" "$ROOT/build/windows/" || exit 1
ls -la "$ROOT/build/windows/DragonCheck.exe" "$ROOT/build/windows/THIRD-PARTY-LICENSES.txt"
