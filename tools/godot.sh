#!/bin/sh
# Starts Godot (console build) with the project. Extra arguments are passed through.
GODOT="$LOCALAPPDATA/Microsoft/WinGet/Packages/GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe/Godot_v4.7.2-stable_win64_console.exe"
DIR="$(cd "$(dirname "$0")/../game" && pwd -W 2>/dev/null || pwd)"
exec "$GODOT" --path "$DIR" "$@"
