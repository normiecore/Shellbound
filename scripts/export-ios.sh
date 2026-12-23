#!/bin/bash
# Exports the game as an Xcode project in build/ios. No Apple account needed; runs on Linux or macOS.
#   scripts/export-ios.sh [build number shown in the game]
# SHELLBOUND_STORE=1.0.0 makes the App Store's version: that version number, no frame count and no pages for testers.
# The team ID in game/export_presets.cfg is a stand-in that Godot insists on; the real one is given
# to Xcode when it signs.
set -euo pipefail
cd "$(dirname "$0")/.."
godot="$(scripts/install-godot.sh)"
rm -rf build/ios
mkdir -p build/ios
kept=""
tidy() {
  rm -f game/build.txt
  if [ -n "$kept" ]; then cp "$kept/project.godot" "$kept/export_presets.cfg" game/ && rm -rf "$kept"; fi
}
trap tidy EXIT
if [ $# -gt 0 ]; then echo "$1" > game/build.txt; fi
if [ -n "${SHELLBOUND_STORE:-}" ]; then
  [[ "$SHELLBOUND_STORE" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "SHELLBOUND_STORE must be a version such as 1.0.0" >&2; exit 1; }
  kept="$(mktemp -d)"
  cp game/project.godot game/export_presets.cfg "$kept/"
  python3 - "$SHELLBOUND_STORE" <<'PY'
import re, sys
for path, swaps in {
    "game/project.godot": [(r'^config/version=.*$', f'config/version="{sys.argv[1]}"'), (r'^test_version=true$', "test_version=false")],
    "game/export_presets.cfg": [(r'^application/short_version=.*$', f'application/short_version="{sys.argv[1]}"')],
}.items():
    text = open(path).read()
    for old, new in swaps:
        text, n = re.subn(old, new, text, flags=re.M)
        if n != 1:
            sys.exit(f"{path}: expected one line like {old}, found {n}")
    open(path, "w").write(text)
PY
fi
# Godot 4.8 can crash as it closes after the very first import of a project with a native library. The work is done by then.
"$godot" --headless --path game --import || "$godot" --headless --path game --import
"$godot" --headless --path game --export-release iOS "$PWD/build/ios/Shellbound.xcodeproj" > build/export.log 2>&1 \
  || { tail -60 build/export.log; exit 1; }
# Godot can report an export problem and still exit with success.
if grep -E '^(.\[[0-9;]*m)*(SCRIPT )?ERROR:' build/export.log; then echo "Godot reported export errors" >&2; exit 1; fi
for file in Shellbound.xcodeproj/project.pbxproj Shellbound.pck PrivacyInfo.xcprivacy; do
  [ -s "build/ios/$file" ] || { echo "Export is missing $file" >&2; tail -60 build/export.log; exit 1; }
done
echo "Exported build/ios/Shellbound.xcodeproj"
