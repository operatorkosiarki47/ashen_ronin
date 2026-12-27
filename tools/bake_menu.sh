#!/usr/bin/env bash
# Paints the menu's pictures (backdrop, foes, weapon thumbnails) into
# art/menu_gallery.res. Run it after changing a fighter, a weapon or the backdrop.
cd "$(dirname "$0")/.." || exit 1
G="${GODOT:-/c/Users/HP Omen/Desktop/Godot_v4.8-stable_win64.exe/Godot_v4.8-stable_win64_console.exe}"
timeout 120 "$G" --path . --rendering-method forward_plus --position -1700,80 --resolution 1920x1080 -s res://tools/bake_menu.gd 2>&1 | grep -vE "^Godot|^Vulkan|^OpenGL|^D3D|^$"
