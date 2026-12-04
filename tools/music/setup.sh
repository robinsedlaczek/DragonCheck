#!/bin/sh
# Prepares this working copy for rendering the music (tools/render-music.sh). Needed once.
#   - Python environment tools/music/.venv with NumPy, SciPy and soundfile
#   - the string instruments of the VSCO-2 Community Edition (CC0) in external/vsco2-ce
# Both folders are ignored by git. Nothing is installed outside the working copy.
set -e
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
VENV="$ROOT/tools/music/.venv"
LIBRARY="$ROOT/external/vsco2-ce"
# The state of the library the music was rendered with.
COMMIT=440300901dfe9275fd84e0b7763af1f8443ae62e

if [ ! -d "$VENV" ]; then
	python -m venv "$VENV"
fi
PY="$VENV/Scripts/python"
[ -x "$PY" ] || PY="$VENV/bin/python"
"$PY" -m pip install -q -r "$ROOT/tools/music/requirements.txt"

if [ ! -d "$LIBRARY/.git" ]; then
	mkdir -p "$ROOT/external"
	git clone -q --filter=blob:none --sparse --no-checkout https://github.com/sgossner/VSCO-2-CE.git "$LIBRARY"
fi
cd "$LIBRARY"
# Only the instruments the pieces use (about 1.3 GB of the 2.3 GB of the collection).
git sparse-checkout set "Strings" "Woodwinds" "Percussion" 	"Brass/F Horn" "Brass/Tenor Trombone" "Brass/Trumpet" "Brass/Tuba"
git checkout -q "$COMMIT"
echo "Ready: $("$PY" --version), samples in $LIBRARY"
