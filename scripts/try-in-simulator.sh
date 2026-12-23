#!/bin/bash
# Runs the finished iPhone app in a simulator and fails unless the game finds its link to Apple. macOS on Apple silicon only.
#   scripts/try-in-simulator.sh path/to/Shellbound.app
# Godot's own simulator library is Intel only, so this takes the real iPhone program and relabels a copy for the simulator.
set -euo pipefail
cd "$(dirname "$0")/.."
work=build/simulator
rm -rf "$work"
mkdir -p "$work"
app="$work/Shellbound.app"
cp -R "$1" "$app"
xcrun vtool -arch arm64 -set-build-version iossim 15.0 "$(xcrun --sdk iphonesimulator --show-sdk-version)" -replace -output "$work/program" "$app/Shellbound"
mv "$work/program" "$app/Shellbound"
chmod +x "$app/Shellbound"
plutil -replace CFBundleSupportedPlatforms -json '["iPhoneSimulator"]' "$app/Info.plist"
plutil -replace DTPlatformName -string iphonesimulator "$app/Info.plist"
rm -rf "$app/_CodeSignature" "$app/embedded.mobileprovision"
codesign --force --sign - --timestamp=none "$app"
phone="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = [d["udid"] for r, ds in json.load(sys.stdin)["devices"].items() if "iOS" in r for d in ds if d["name"].startswith("iPhone")]
print(found[-1])')"
xcrun simctl boot "$phone" || true
xcrun simctl bootstatus "$phone" -b > "$work/boot.log"
trap 'xcrun simctl shutdown "$phone" || true' EXIT
xcrun simctl install "$phone" "$app"
id="$(plutil -extract CFBundleIdentifier raw "$app/Info.plist")"
# The simulator has no shared Metal heaps, and stops a program that asks for one.
export SIMCTL_CHILD_MVK_CONFIG_USE_MTLHEAP=0
xcrun simctl launch --console-pty --terminate-running-process "$phone" "$id" --verbose > "$work/game.log" 2>&1 &
for _ in $(seq 60); do
  if grep -aqE "Link to Apple: (yes|no)" "$work/game.log"; then break; fi
  sleep 2
done
xcrun simctl io "$phone" screenshot --display=1 "$work/screen.png" || true
xcrun simctl spawn "$phone" log show --last 5m --style compact --predicate 'process == "Shellbound"' > "$work/system.log" 2>&1 || true
head -c 9000 "$work/game.log"
if ! grep -aq "Link to Apple: yes" "$work/game.log" "$work/system.log"; then
  echo "::error::The game did not find its link to Apple"
  grep -aE "GDExtension|Link to Apple|dyld|crash|ERROR" "$work/system.log" | head -40 || true
  find ~/Library/Logs/DiagnosticReports -name "Shellbound*" -newer "$work/boot.log" -exec grep -aoE '"symbol":"[^"]*"' {} \; | head -30 || true
  exit 1
fi
