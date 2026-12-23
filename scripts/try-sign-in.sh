#!/bin/bash
# Asks for Game Center sign-in in a simulator with no Apple account, through the real native/apple_link/apple.m, and
# fails if the game would be left waiting without a word. If the little app never gets as far as asking, that says nothing
# about the game, so it only warns. macOS on Apple silicon only.
set -euo pipefail
cd "$(dirname "$0")/.."
work=build/sign-in app=build/sign-in/Try.app id=com.normiecore.shellbound
rm -rf "$work"
mkdir -p "$app"
# A simulator reads what an app is allowed from inside the program. The same thing in its signature gets it killed at launch.
cat > "$work/allowed.plist" <<X
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict><key>application-identifier</key><string>TEAMID0000.$id</string>
<key>com.apple.developer.game-center</key><true/></dict></plist>
X
derq query -f xml -i "$work/allowed.plist" -o "$work/allowed.der" --raw
xcrun --sdk iphonesimulator clang -isysroot "$(xcrun --sdk iphonesimulator --show-sdk-path)" -target arm64-apple-ios15.0-simulator \
  -fobjc-arc -fmodules -Wall native/apple_link/apple.m native/apple_link/try/main.m -o "$app/Try" \
  -Wl,-sectcreate,__TEXT,__entitlements,"$work/allowed.plist" -Wl,-sectcreate,__TEXT,__ents_der,"$work/allowed.der"
cat > "$app/Info.plist" <<X
<?xml version="1.0" encoding="UTF-8"?>
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>$id</string><key>CFBundleExecutable</key><string>Try</string>
<key>CFBundleName</key><string>Try</string><key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1.0</string><key>CFBundleVersion</key><string>1</string>
<key>MinimumOSVersion</key><string>15.0</string><key>UILaunchScreen</key><dict/>
<key>UIApplicationSceneManifest</key><dict><key>UIApplicationSupportsMultipleScenes</key><false/></dict>
</dict></plist>
X
codesign --force --sign - --timestamp=none "$app"
phone="$(xcrun simctl list devices available -j | python3 -c '
import json, sys
found = [d["udid"] for r, ds in json.load(sys.stdin)["devices"].items() if "iOS" in r for d in ds if d["name"].startswith("iPhone")]
print(found[-1])')"
xcrun simctl boot "$phone" || true
xcrun simctl bootstatus "$phone" -b > "$work/boot.log"
xcrun simctl install "$phone" "$app"
xcrun simctl launch --console-pty --terminate-running-process "$phone" "$id" > "$work/said.log" 2>&1 &
playing=$!
heard='"(signed_in|sign_in_failed|sign_in_page)"'
until_said() {  # pattern, seconds
  local end=$((SECONDS + $2))
  while [ $SECONDS -lt $end ]; do
    if grep -aqE "$1" "$work/said.log"; then return 0; fi
    sleep 1
  done
  return 1
}
until_said "asked: 1" 180 && until_said "$heard" 60 || true
xcrun simctl io "$phone" screenshot "$work/screen.png" 2> /dev/null || true
cat "$work/said.log"
answer=0
if grep -aqE "$heard" "$work/said.log"; then
  echo "ok      sign-in gets an answer"
elif grep -aq "asked: 1" "$work/said.log"; then
  echo "::error::Asked for Game Center sign-in and heard nothing"
  answer=1
else
  echo "::warning::The sign-in check could not run: its app never got as far as asking"
  running="$(sed -n "s/.*$id: \([0-9]*\).*/\1/p" "$work/said.log" | head -1)"
  if [ -n "$running" ]; then sample "$running" 2 2> /dev/null | sed -n '/Call graph/,/Total number/p' | head -60 || true; fi
fi
xcrun simctl uninstall "$phone" "$id" || true
kill $playing 2> /dev/null || true
exit $answer
