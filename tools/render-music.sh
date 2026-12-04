#!/bin/sh
# Renders the pieces of music that are played by recorded instruments and puts the Ogg files into
# the game (game/audio/music). Run tools/music/setup.sh once before.
#   tools/render-music.sh                   all pieces
#   tools/render-music.sh meadow            only this piece
#   tools/render-music.sh berlin clouds     only these pieces
# The notes come from the game (StringPieces and Scores); the copy the files were rendered from is
# kept in tools/music/rendered, so that a test notices notes that were changed without rendering
# again.
DIR="$(cd "$(dirname "$0")" && pwd)"
ROOT="$(cd "$DIR/.." && pwd)"
PY="$ROOT/tools/music/.venv/Scripts/python"
[ -x "$PY" ] || PY="$ROOT/tools/music/.venv/bin/python"
LIBRARY="$ROOT/external/vsco2-ce"
if [ ! -x "$PY" ] || [ ! -d "$LIBRARY/Strings" ] || [ ! -d "$LIBRARY/Woodwinds" ]; then
	echo "Python environment or sample library missing: run tools/music/setup.sh first."
	exit 1
fi
NOTES="$ROOT/tools/music/rendered"
FRESH="$ROOT/tools/music/.fresh"
rm -rf "$FRESH"
mkdir -p "$NOTES" "$FRESH" "$ROOT/game/audio/music"
FRESH_ARG="$(cd "$FRESH" && pwd -W 2>/dev/null || pwd)"
"$DIR/godot.sh" --headless -- --dump-music="$FRESH_ARG" | grep "Music notes written"
CODE=0
for FILE in "$FRESH"/*.json; do
	ID="$(basename "$FILE" .json)"
	if [ $# -gt 0 ]; then
		WANTED=0
		for ARG in "$@"; do [ "$ARG" = "$ID" ] && WANTED=1; done
		[ $WANTED = 1 ] || continue
	fi
	# Only the notes of a piece that was rendered are kept as "rendered from".
	if "$PY" -I "$ROOT/tools/music/render.py" --piece "$FILE" --out "$ROOT/game/audio/music/$ID.ogg" --library "$LIBRARY"; then
		cp "$FILE" "$NOTES/$ID.json"
	else
		CODE=1
	fi
done
rm -rf "$FRESH"
# Let Godot take in the new files.
"$DIR/godot.sh" --headless --import >/dev/null 2>&1
exit $CODE
