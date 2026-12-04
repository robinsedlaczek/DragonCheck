#!/bin/sh
# Renders the pieces of music that are played by recorded instruments and puts the Ogg files into
# the game (game/audio/music). Run tools/music/setup.sh once before.
#   tools/render-music.sh            all pieces
#   tools/render-music.sh meadow     only this piece
# The notes come from the game (StringPieces); the copy the files were rendered from is kept in
# tools/music/rendered, so that a test notices notes that were changed without rendering again.
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
PY="$ROOT/tools/music/.venv/Scripts/python"
[ -x "$PY" ] || PY="$ROOT/tools/music/.venv/bin/python"
LIBRARY="$ROOT/external/vsco2-ce"
if [ ! -x "$PY" ] || [ ! -d "$LIBRARY/Strings" ]; then
	echo "Python environment or sample library missing: run tools/music/setup.sh first."
	exit 1
fi
NOTES="$ROOT/tools/music/rendered"
mkdir -p "$NOTES" "$ROOT/game/audio/music"
NOTES_ARG="$(cd "$NOTES" && pwd -W 2>/dev/null || pwd)"
"$DIR/godot.sh" --headless -- --dump-music="$NOTES_ARG" | grep "Music notes written"
CODE=0
for FILE in "$NOTES"/*.json; do
	ID="$(basename "$FILE" .json)"
	[ -n "$1" ] && [ "$1" != "$ID" ] && continue
	"$PY" -I "$ROOT/tools/music/render.py" --piece "$FILE" --out "$ROOT/game/audio/music/$ID.ogg" --library "$LIBRARY" || CODE=1
done
# Let Godot take in the new files.
"$DIR/godot.sh" --headless --import >/dev/null 2>&1
exit $CODE
