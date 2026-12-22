#!/bin/bash
# Exports the game as an Xcode project in build/ios. No Apple account needed; runs on Linux or macOS.
#   scripts/export-ios.sh [build number shown in the game]
# The team ID in game/export_presets.cfg is a stand-in that Godot insists on; the real one is given
# to Xcode when it signs.
set -euo pipefail
cd "$(dirname "$0")/.."
godot="$(scripts/install-godot.sh)"
rm -rf build/ios
mkdir -p build/ios
if [ $# -gt 0 ]; then
  echo "$1" > game/build.txt
  trap 'rm -f game/build.txt' EXIT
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
