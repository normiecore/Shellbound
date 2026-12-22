#!/bin/bash
# Installs the Godot version this game is built with, plus its iOS export template, and prints the
# path of the Godot program. Works on Linux and on Apple Silicon Macs. Downloads are checked against
# scripts/godot.sha512. To change the Godot version, edit it here and update those checksums.
set -euo pipefail
version=4.8
here="$(cd "$(dirname "$0")" && pwd)"
base="https://github.com/godotengine/godot/releases/download/$version-stable"
dir="$HOME/.cache/shellbound-godot/$version"

if [ "$(uname)" = Darwin ]; then
  editor="Godot_v$version-stable_macos.arm64.zip"
  program="$dir/Godot.app/Contents/MacOS/Godot"
  templates="$HOME/Library/Application Support/Godot/export_templates/$version.stable"
else
  editor="Godot_v$version-stable_linux.x86_64.zip"
  program="$dir/Godot_v$version-stable_linux.x86_64"
  templates="$HOME/.local/share/godot/export_templates/$version.stable"
fi

fetch() {
  curl -fsSL --retry 3 -o "$work/$1" "$base/$1"
  (cd "$work" && awk -v name="$1" '$2 == name' "$here/godot.sha512" > sum && [ -s sum ] \
    && { if command -v sha512sum >/dev/null; then sha512sum -c sum; else shasum -a 512 -c sum; fi } >&2)
}

work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$dir" "$templates"
if [ ! -x "$program" ]; then
  fetch "$editor"
  unzip -qo "$work/$editor" -d "$dir"
fi
if [ ! -f "$dir/ios.zip" ]; then
  # The full template download is 1.3 GB; only the iOS part is kept.
  fetch "Godot_v$version-stable_export_templates.tpz"
  unzip -qo -j "$work/Godot_v$version-stable_export_templates.tpz" templates/ios.zip templates/version.txt -d "$dir"
fi
cp "$dir/ios.zip" "$dir/version.txt" "$templates/"
[ -x "$program" ] || { echo "Godot is not at $program" >&2; exit 1; }
echo "$program"
