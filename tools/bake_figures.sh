#!/usr/bin/env bash
# Paints fighters from tools/figures/<who>.gd into art/<who>.res.
#   tools/bake_figures.sh hero warden      (nothing = all)
#   PREVIEW_DIR=/some/folder tools/bake_figures.sh hero    also saves hero_sheet.png
cd "$(dirname "$0")/.." || exit 1
G="${GODOT:-/c/Users/HP Omen/Desktop/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
who="$*"
if [ -z "$who" ]; then for f in tools/figures/*.gd; do who="$who $(basename "$f" .gd)"; done; fi
FIGURES="$who" timeout 300 "$G" --path . --rendering-method forward_plus --position -1700,80 --resolution 320x180 -s res://tools/paint/bake.gd 2>&1 | grep -vE "^Godot|^Vulkan|^OpenGL|^D3D|^$"
