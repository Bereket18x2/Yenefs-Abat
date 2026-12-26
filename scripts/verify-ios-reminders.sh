#!/usr/bin/env bash
set -euo pipefail
sim=$(xcrun simctl list devices available -j | python3 -c 'import json,sys; print(next(d["udid"] for r,ds in reversed(list(json.load(sys.stdin)["devices"].items())) if ".iOS-" in r for d in ds if d["name"].startswith("iPhone")))')
xcrun simctl boot "$sim" || xcrun simctl bootstatus "$sim" -b
xcrun simctl bootstatus "$sim" -b
flutter build ios --simulator --debug --no-codesign --no-pub --target=test/ios_reminder_probe.dart
app=build/ios/iphonesimulator/Runner.app
bundle=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "$app/Info.plist")
xcrun simctl install "$sim" "$app"
brew tap wix/brew
brew install applesimutils
applesimutils --byId "$sim" --bundle "$bundle" --setPermissions notifications=YES
xcrun simctl bootstatus "$sim" -b
dir="$(xcrun simctl get_app_container "$sim" "$bundle" data)/tmp"
wait_for() {
  for ((i=0; i<150; i++)); do
    if [[ -s "$dir/reminder-error" ]]; then cat "$dir/reminder-error"; return 1; fi
    if [[ -s "$dir/reminder-$1" ]]; then return 0; fi
    sleep 1
  done
  echo "Timed out waiting for $1" >&2
  return 1
}
xcrun simctl launch "$sim" "$bundle"
wait_for foreground
xcrun simctl launch "$sim" com.apple.Preferences
wait_for paused
due=$(cat "$dir/reminder-due")
while (( $(date +%s) <= due + 5 )); do sleep 1; done
xcrun simctl launch "$sim" "$bundle"
wait_for background
echo 'Observed a foreground prayer reminder and a private background reminder.'
