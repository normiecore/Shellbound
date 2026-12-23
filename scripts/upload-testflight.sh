#!/bin/bash
# Signs build/Shellbound.xcarchive and uploads it to TestFlight. macOS only. Reads ASC_KEY_ID,
# ASC_ISSUER_ID, ASC_KEY_P8 and APPLE_TEAM_ID from the environment.
set -euo pipefail
cd "$(dirname "$0")/.."
umask 077
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
key="$work/AuthKey_$ASC_KEY_ID.p8"
printf '%s\n' "$ASC_KEY_P8" > "$key"
# testFlightInternalTestingOnly: a build marked so can never go to outside testers or the App Store.
# SHELLBOUND_OUTSIDE=true leaves the mark off a testers' build, so friends outside the team can have it.
if [ -n "${SHELLBOUND_STORE:-}" ] || [ "${SHELLBOUND_OUTSIDE:-}" = true ]; then internal=false; else internal=true; fi
cat > "$work/ExportOptions.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>method</key><string>app-store-connect</string>
  <key>destination</key><string>upload</string>
  <key>teamID</key><string>$APPLE_TEAM_ID</string>
  <key>signingStyle</key><string>automatic</string>
  <key>manageAppVersionAndBuildNumber</key><false/>
  <key>testFlightInternalTestingOnly</key><$internal/>
  <key>uploadSymbols</key><true/>
</dict>
</plist>
PLIST
xcodebuild -exportArchive -archivePath build/Shellbound.xcarchive \
  -exportOptionsPlist "$work/ExportOptions.plist" -exportPath "$work/export" \
  -allowProvisioningUpdates -authenticationKeyPath "$key" \
  -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID" \
  2>&1 | tee build/upload.log
echo "Uploaded. It appears in TestFlight once Apple finishes processing, usually 5 to 30 minutes."
