#!/bin/bash
# Rebuilds game/look/better.res: rounded copies of the game's models with stored soft light. Run it after changing
# any model, or that model falls back to its plain shape. Needs Python with `pip install bpy numpy`, and xvfb-run on Linux.
#   scripts/improve-meshes.sh [python]
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-$(scripts/install-godot.sh)}" python="${1:-python3}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
"$godot" --headless --path game --import > /dev/null 2>&1
PLAIN=1 xvfb-run -a "$godot" --path game --rendering-driver opengl3 --audio-driver Dummy --resolution 64x64 -s res://tests/collect.gd -- "$work/plain"
"$python" game/tools/improve_meshes.py "$work/plain" "$work/better"
"$godot" --headless --path game -s res://tests/store.gd -- "$work/better"
ls -la game/look/better.res
