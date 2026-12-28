#!/bin/bash
# Builds the app with its self-test switched on, runs it on a simulator and checks the results.
set -euo pipefail
APP=app.recipebook.personal
OUT=build/check
mkdir -p $OUT

EXPO_PUBLIC_SELF_TEST=1 EXPO_PUBLIC_CLAUDE_URL=http://localhost:8787 xcodebuild -workspace ios/RecipeBook.xcworkspace -scheme RecipeBook -configuration Release \
  -sdk iphonesimulator -destination 'generic/platform=iOS Simulator' -derivedDataPath build/sim ARCHS="$(uname -m)" -quiet

DEVICE=$(xcrun simctl list devices available -j | node -e '
  const d = Object.entries(JSON.parse(require("fs").readFileSync(0)).devices).filter(([k]) => k.includes("iOS")).flatMap(([, v]) => v);
  console.log(d.findLast((x) => /^iPhone/.test(x.name)).udid)')
xcrun simctl boot "$DEVICE"
xcrun simctl bootstatus "$DEVICE" -b >/dev/null
node test/fake-claude.mjs & FAKE=$!
trap 'kill $FAKE' EXIT

xcrun simctl install "$DEVICE" build/sim/Build/Products/Release-iphonesimulator/RecipeBook.app
xcrun simctl launch "$DEVICE" $APP
RESULT="$(xcrun simctl get_app_container "$DEVICE" $APP data)/Documents/self-test.json"
for _ in $(seq 180); do [ -s "$RESULT" ] && break; sleep 1; done
sleep 2
xcrun simctl io "$DEVICE" screenshot $OUT/home.png
sleep 10
xcrun simctl io "$DEVICE" screenshot $OUT/draft.png
cp "$RESULT" $OUT/ || { echo "The app never finished its self-test."; exit 1; }
cat "$RESULT"
node -e 'const r = Object.values(JSON.parse(require("fs").readFileSync(process.argv[1]))); process.exit(r.length === 6 && r.every((x) => x === "ok") ? 0 : 1)' "$RESULT"
