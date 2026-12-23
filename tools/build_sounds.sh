#!/usr/bin/env bash
# Rebuilds the sound effects from tools/sound_recipes.gd into audio/sfx.
#   tools/build_sounds.sh             all of them (about a minute)
#   tools/build_sounds.sh hit slam    only names containing "hit" or "slam"
cd "$(dirname "$0")/.." || exit 1
GODOT="${GODOT:-/c/Users/HP Omen/Desktop/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
ONLY=$(IFS=,; echo "$*") "$GODOT" --headless --path . -s res://tools/build_sounds.gd
