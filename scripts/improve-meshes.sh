#!/bin/bash
# Brings game/look/better.res up to date: rounded copies of the game's models with stored soft light. A model without one
# shows its plain shape. Only new and changed models are done again, unless ALL=1. Needs Python with
# `pip install bpy numpy`, and xvfb-run on Linux.
#   scripts/improve-meshes.sh [python]
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-$(scripts/install-godot.sh)}" python="${1:-python3}"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
"$godot" --headless --path game --import > /dev/null 2>&1 || true
PLAIN=1 xvfb-run -a "$godot" --path game --rendering-driver opengl3 --audio-driver Dummy --resolution 64x64 -s res://tests/collect.gd -- "$work/plain" | tee "$work/said"
grep -q "to round" "$work/said" || { echo "The models could not be collected" >&2; exit 1; }
"$python" game/tools/improve_meshes.py "$work/plain" "$work/better"
"$godot" --headless --path game -s res://tests/store.gd -- "$work/better" "$work/plain.keep.res"
ls -la game/look/better.res
