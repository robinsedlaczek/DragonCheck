#!/bin/sh
# Takes the comparison pictures of the photographed surfaces: every world from a fixed place, once
# with the graphics level "Standard" (computed surfaces) and once with "Hoch" (photographed ones).
#   tools/textures/compare.sh [<world> ...]      -> docs/images/photo-<world>-before.png / -after.png
DIR="$(cd "$(dirname "$0")/../.." && pwd)"
OUT="$DIR/docs/images"
shot() { # <name> <scene options> <camera>
	for LEVEL in standard high; do
		[ "$LEVEL" = standard ] && END=before || END=after
		"$DIR/tools/godot.sh" --path "$DIR/game" --windowed -- $2 --cam="$3" --gfx=$LEVEL \
			--shot="$OUT/photo-$1-$END.png" --shot-delay=5 2>&1 | grep -iE "error|Screenshot"
	done
}
WORLDS="${*:-castle village berlin pigeons silvester volcano clouds scifi deathstar meadow}"
for WORLD in $WORLDS; do
	case "$WORLD" in
		castle) shot castle "--race=medieval --autopilot" "75,80,85,0,72,0" ;;
		village) shot village "--race=medieval --autopilot" "-215,38,330,-250,20,285" ;;
		berlin) shot berlin "--race=berlin --autopilot" "55,16,70,0,14,0" ;;
		pigeons) shot pigeons "--race=pigeons --autopilot" "60,30,90,0,14,0" ;;
		silvester) shot silvester "--race=silvester --autopilot" "-262,22,46,-300,10,0" ;;
		volcano) shot volcano "--race=volcano --autopilot" "620,60,620,0,120,0" ;;
		clouds) shot clouds "--race=clouds --autopilot" "90,150,160,0,120,0" ;;
		scifi) shot scifi "--race=scifi --autopilot" "40,30,60,0,60,-200" ;;
		deathstar) shot deathstar "--race=deathstar --autopilot" "40,40,60,0,0,-60" ;;
		meadow) shot meadow "--no-splash" "-8,6,8,-20,4,-36" ;;
	esac
done
