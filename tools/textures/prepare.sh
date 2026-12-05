#!/bin/sh
# Prepares the photographed surfaces in game/textures for the game (after tools/textures/fetch.py):
# import settings (compressed for the graphics card, with smaller copies for the distance, relief
# pictures marked as such), then the mean colors.
#   python -I tools/textures/fetch.py && tools/textures/prepare.sh
DIR="$(cd "$(dirname "$0")/.." && pwd)"
GAME="$DIR/../game"
# 1. Pack and measure, then let the engine write its import files.
"$DIR/godot.sh" --headless -s ../tools/textures/measure.gd 2>&1 | grep -E "mean|packed|ERROR"
"$DIR/godot.sh" --headless --import >/dev/null 2>&1
# 2. Set what the surfaces need.
for FILE in "$GAME"/textures/*.jpg.import; do
	sed -i \
		-e 's/^compress\/mode=.*/compress\/mode=2/' \
		-e 's/^mipmaps\/generate=.*/mipmaps\/generate=true/' \
		-e 's/^detect_3d\/compress_to=.*/detect_3d\/compress_to=0/' \
		"$FILE"
	case "$FILE" in
		*_normal.jpg.import) sed -i -e 's/^compress\/normal_map=.*/compress\/normal_map=1/' "$FILE" ;;
	esac
done
# 3. Import again with these settings.
"$DIR/godot.sh" --headless --import >/dev/null 2>&1
