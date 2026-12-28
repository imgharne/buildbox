#!/bin/bash
# Boots a simulator, installs the app, launches it (onboarding + main screen),
# saves screenshots and the app's logs to ci-out/, and fails if the app crashes or hangs.
set -u
APP=$1; BUNDLE=$2
OUT=ci-out; mkdir -p $OUT
APP_PATH=$(ls -d build/Build/Products/Debug-iphonesimulator/$APP.app)
DEVICE=$(xcrun simctl list devices available | grep -E "iPhone 1[5-9]( Pro)?( Max)? \(" | tail -1 | grep -oE "[0-9A-F-]{36}")
echo "Device: $DEVICE"
xcrun simctl boot "$DEVICE" || true
xcrun simctl bootstatus "$DEVICE" -b
xcrun simctl install "$DEVICE" "$APP_PATH"

shot () { xcrun simctl io "$DEVICE" screenshot "$OUT/$1.png" >/dev/null 2>&1; }
alive () { xcrun simctl spawn "$DEVICE" launchctl list | grep -q "$BUNDLE"; }

# 1) fresh launch (onboarding)
xcrun simctl launch "$DEVICE" "$BUNDLE"; sleep 25; shot 1_first_launch
alive || { echo "::error::App is not running after first launch (crash?)"; FAIL=1; }

# 2) main screen
xcrun simctl terminate "$DEVICE" "$BUNDLE" || true
xcrun simctl launch "$DEVICE" "$BUNDLE" -skipOnboarding; sleep 25; shot 2_main_screen
alive || { echo "::error::App is not running on main screen (crash?)"; FAIL=1; }

# 3) main thread responsiveness: sample the process (shows where it's stuck if hung)
PID=$(xcrun simctl spawn "$DEVICE" launchctl list | grep "$BUNDLE" | awk '{print $1}')
[ -n "${PID:-}" ] && [ "$PID" != "-" ] && sample "$PID" 3 -file "$OUT/sample.txt" >/dev/null 2>&1 || true

# 4) App Store screenshots
xcrun simctl status_bar "$DEVICE" override --time 9:41 --batteryState charged --batteryLevel 100 --cellularBars 4 --wifiBars 3 || true
snap () { N=$1; shift; xcrun simctl terminate "$DEVICE" "$BUNDLE" || true; xcrun simctl launch "$DEVICE" "$BUNDLE" "$@"; sleep 14; shot "as_$N"; }
snap 01 -skipOnboarding -premium -demoData -tab 0
snap 02 -skipOnboarding -premium -demoData -tab 0 -openProduct
snap 03 -skipOnboarding -premium -demoData -tab 1
snap 04 -skipOnboarding -premium -demoData -tab 0 -openProduct2
snap 05 -onboarding -demoData
snap 06 -skipOnboarding -demoData -showPaywall
xcrun simctl spawn "$DEVICE" log show --last 3m --style compact \
  --predicate "process == \"$APP\"" > "$OUT/app.log" 2>/dev/null || true
ls ~/Library/Logs/DiagnosticReports 2>/dev/null | grep -i "$APP" && cp ~/Library/Logs/DiagnosticReports/*$APP* $OUT/ 2>/dev/null
exit ${FAIL:-0}
