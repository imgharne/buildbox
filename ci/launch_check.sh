#!/bin/bash
# Build check + screenshots. Usage: ci/launch_check.sh APP BUNDLE
set -u
APP=$1; BUNDLE=$2
OUT=ci-out; mkdir -p $OUT
APP_PATH=$(ls -d build/Build/Products/Debug-iphonesimulator/$APP.app)
DEVICE=$(xcrun simctl list devices available | grep -E "iPhone 1[5-9] Pro Max \(" | tail -1 | grep -oE "[0-9A-F-]{36}")
[ -z "$DEVICE" ] && DEVICE=$(xcrun simctl list devices available | grep -E "iPhone" | tail -1 | grep -oE "[0-9A-F-]{36}")
echo "Device: $DEVICE"
xcrun simctl boot "$DEVICE" || true
xcrun simctl bootstatus "$DEVICE" -b
xcrun simctl status_bar "$DEVICE" override --time "9:41" --batteryState charged --batteryLevel 100 --wifiBars 3 --cellularBars 4 || true
xcrun simctl install "$DEVICE" "$APP_PATH"
shot () { xcrun simctl io "$DEVICE" screenshot "$OUT/$1.png" >/dev/null 2>&1; }
alive () { xcrun simctl spawn "$DEVICE" launchctl list | grep -q "$BUNDLE"; }

xcrun simctl launch "$DEVICE" "$BUNDLE"; sleep 20; shot 1_first_launch
alive || { echo "::error::App is not running after first launch (crash?)"; FAIL=1; }
xcrun simctl terminate "$DEVICE" "$BUNDLE" || true
xcrun simctl launch "$DEVICE" "$BUNDLE" -skipOnboarding; sleep 15; shot 2_hard_paywall
alive || { echo "::error::App is not running on paywall (crash?)"; FAIL=1; }

i=0
while IFS= read -r ARGS; do
  [ -z "$ARGS" ] && continue
  xcrun simctl terminate "$DEVICE" "$BUNDLE" || true
  xcrun simctl launch "$DEVICE" "$BUNDLE" -skipOnboarding -demoData -premium $ARGS; sleep 10; shot "3_$i"
  alive || { echo "::error::App crashed with $ARGS"; FAIL=1; }
  i=$((i+1))
done < ci/shots.txt

xcrun simctl terminate "$DEVICE" "$BUNDLE"; xcrun simctl launch "$DEVICE" "$BUNDLE" -skipOnboarding -showPaywall; sleep 20; shot paywall
xcrun simctl spawn "$DEVICE" log show --last 5m --style compact --predicate "process == \"$APP\"" > "$OUT/app.log" 2>/dev/null || true
ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -i "$APP" && cp ~/Library/Logs/DiagnosticReports/*$APP* $OUT/ 2>/dev/null
exit ${FAIL:-0}
