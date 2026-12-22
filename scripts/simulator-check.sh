#!/bin/bash
# Runs the game in an iPhone simulator with a home saved by the first TestFlight build (20261222.1456), and checks
# that it opens and is still there afterwards. macOS only. Run scripts/export-ios.sh first.
#   scripts/simulator-check.sh [folder for pictures]
set -euo pipefail
cd "$(dirname "$0")/.."
out="${1:-build/simulator}"
mkdir -p "$out"
bundle=com.normiecore.shellbound
xcodebuild -project build/ios/Shellbound.xcodeproj -scheme Shellbound -configuration Release -sdk iphonesimulator \
  -destination 'generic/platform=iOS Simulator' -derivedDataPath build/sim ARCHS=arm64 CODE_SIGNING_ALLOWED=NO build > build/simulator.log 2>&1 \
  || { grep -m 30 -E 'error:|Undefined symbol' build/simulator.log || true; tail -30 build/simulator.log; exit 1; }
app=$(find build/sim/Build/Products -name Shellbound.app -maxdepth 2 | head -1)
phone=$(xcrun simctl list devices available -j | python3 -c "
import json, sys
all = [d for r, ds in sorted(json.load(sys.stdin)['devices'].items()) if 'iOS' in r for d in ds if d['name'].startswith('iPhone')]
print(all[-1]['udid'])")
xcrun simctl boot "$phone" || true
xcrun simctl bootstatus "$phone" -b > /dev/null
xcrun simctl install "$phone" "$app"
documents="$(xcrun simctl get_app_container "$phone" "$bundle" data)/Documents"
mkdir -p "$documents"
cp game/tests/home_20261222.json "$documents/home.json"
xcrun simctl launch --stdout="$PWD/$out/game.log" --stderr="$PWD/$out/errors.log" "$phone" "$bundle"
sleep 45
xcrun simctl io "$phone" screenshot "$out/home.png" || true
running=$(xcrun simctl spawn "$phone" launchctl list | grep -c "$bundle" || true)
xcrun simctl terminate "$phone" "$bundle" || true
cp "$documents/home.json" "$out/home-after.json"
cat "$out/game.log" "$out/errors.log" | tail -30
[ "$running" -gt 0 ] || { echo "::error::The game was no longer running after 45 seconds"; exit 1; }
python3 - "$out/home-after.json" <<'P'
import json, sys
before, after = json.load(open("game/tests/home_20261222.json")), json.load(open(sys.argv[1]))
missing = {i["uid"] for i in before["home"]["items"] + before["home"]["plants"]} - {i["uid"] for i in after["home"]["items"] + after["home"]["plants"]}
assert not missing, f"things have gone from the home: {missing}"
assert after["crab"]["name"] == before["crab"]["name"], "the crab lost its name"
assert after["last_seen_utc"] != before["last_seen_utc"], "the game never opened this home"
print("The old home opened, with everything in it")
P
