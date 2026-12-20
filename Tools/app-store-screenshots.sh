#!/bin/bash
# Takes the App Store screenshots on one store device and saves them to
# AppStore/screenshots/<device>/ (not committed: run again to regenerate).
#
#   Tools/app-store-screenshots.sh iphone   # 6.9" iPhone 17 Pro Max, 1320×2868
#   Tools/app-store-screenshots.sh ipad     # 13" iPad Pro (M5),     2064×2752
#   Tools/app-store-screenshots.sh watch    # Apple Watch Ultra 3,    422×514
#   Tools/app-store-screenshots.sh duo      # iPhone Duo: outer/ 1398×2034,
#                                           #   inner/ 2853×2007 (open book)
#
# The phone, iPad and Duo shots come from LugatAppUITests/AppStoreScreenshots;
# the watch has no UI tests, so its shots are taken with simctl. simctl can't
# move the Duo's hinge: the script waits for you to close the device, takes
# the outer screen's shots, then waits for you to open it flat (in Xcode's
# simulator window) and takes the inner screen's. The status bar reads 9:41
# with full battery and signal (the watch shows the real time: watchOS has no
# status bar override). The script's own simulator is shut down at the end.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
PROJECT="$ROOT/LugatApp/LugatApp.xcodeproj"
WORK="${TMPDIR:-/tmp}/lugat-screenshots"
DEVICE_KIND="${1:?usage: $0 iphone|ipad|watch|duo}"

case "$DEVICE_KIND" in
  iphone) NAME="iPhone 17 Pro Max";        RUNTIME="iOS-26" ;;
  ipad)   NAME="iPad Pro 13-inch (M5)";     RUNTIME="iOS-26" ;;
  watch)  NAME="Apple Watch Ultra 3 (49mm)"; RUNTIME="watchOS-26" ;;
  duo)    NAME="iPhone Duo";                RUNTIME="iOS-27" ;;
  *) echo "unknown device: $DEVICE_KIND" >&2; exit 2 ;;
esac

# A simulator of its own ("Lügat Mağaza <kind>"), so the shots never depend
# on, or change, the simulators used for development. Created on the first
# run with the newest runtime of that OS family, then set up once: Turkish
# language and region (status bar date, system sheets) and, on iPad, full
# screen apps (no window resize handle in the corner).
SIM_NAME="Lügat Mağaza $DEVICE_KIND"
lookup() {
  xcrun simctl list devices available -j | python3 -c '
import json, sys
for devices in json.load(sys.stdin)["devices"].values():
    for d in devices:
        if d["name"] == sys.argv[1]:
            print(d["udid"]); sys.exit()
' "$SIM_NAME"
}
UDID="$(lookup)"
FRESH=0
if [ -z "$UDID" ]; then
  RUNTIME_ID="$(xcrun simctl list runtimes available -j | python3 -c '
import json, sys
ids = [r["identifier"] for r in json.load(sys.stdin)["runtimes"] if sys.argv[1] in r["identifier"]]
print(sorted(ids, key=lambda i: [int(x) for x in i.rsplit(".", 1)[-1].split("-")[1:]])[-1] if ids else "")
' "$RUNTIME")"
  TYPE_ID="$(xcrun simctl list devicetypes -j | python3 -c '
import json, sys
print(next((t["identifier"] for t in json.load(sys.stdin)["devicetypes"] if t["name"] == sys.argv[1]), ""))
' "$NAME")"
  [ -n "$RUNTIME_ID" ] && [ -n "$TYPE_ID" ] || { echo "Need the $NAME simulator and a $RUNTIME runtime (Xcode › Settings › Components)." >&2; exit 1; }
  UDID="$(xcrun simctl create "$SIM_NAME" "$TYPE_ID" "$RUNTIME_ID")"
  FRESH=1
  echo "Created \"$SIM_NAME\" ($TYPE_ID, $RUNTIME_ID)"
fi

OUT="$ROOT/AppStore/screenshots/$DEVICE_KIND"
rm -rf "$OUT" "$WORK/$DEVICE_KIND"
mkdir -p "$OUT" "$WORK/$DEVICE_KIND"

boot() {
  xcrun simctl boot "$UDID" 2>/dev/null || true
  xcrun simctl bootstatus "$UDID" >/dev/null
  sleep 5
}
cleanup() {
  xcrun simctl status_bar "$UDID" clear 2>/dev/null || true
  xcrun simctl shutdown "$UDID" 2>/dev/null || true
}
trap cleanup EXIT

# Runs the AppStoreScreenshots UI test and saves its images to $1, named
# after their attachments ("02-madde_0_<uuid>.png" → "02-madde.png").
ui_shots() {
  local dest="$1" run
  run="$WORK/$DEVICE_KIND/run-$(basename "$1")"
  mkdir -p "$dest" "$run"
  TEST_RUNNER_LUGAT_SCREENSHOTS=1 xcodebuild test -project "$PROJECT" -scheme LugatApp \
    -destination "platform=iOS Simulator,id=$UDID" \
    -only-testing:LugatAppUITests/AppStoreScreenshots \
    -derivedDataPath "$WORK/dd" -resultBundlePath "$run/result.xcresult" >"$run/test.log" 2>&1 \
    || { grep -E "error|failed|XCTAssert" "$run/test.log" | tail -20; exit 1; }
  xcrun xcresulttool export attachments --path "$run/result.xcresult" --output-path "$run/attachments" >/dev/null
  python3 -c '
import json, os, shutil, sys
export, out = sys.argv[1], sys.argv[2]
for test in json.load(open(os.path.join(export, "manifest.json"))):
    for item in test.get("attachments", []):
        name = item["suggestedHumanReadableName"].split("_")[0]
        shutil.copy(os.path.join(export, item["exportedFileName"]), os.path.join(out, name + ".png"))
' "$run/attachments" "$dest"
}

# iPhone Duo: which screen is lit, "outer" or "inner". simctl names the outer
# screen "primary" and the inner one "primary-1". A dark screen's screenshot
# is a black frame of a few hundred KB; a lit one is several MB.
lit_screen() {
  local shot="$WORK/$DEVICE_KIND/probe.png" screen display
  for screen in outer inner; do
    display=primary; [ "$screen" = inner ] && display=primary-1
    xcrun simctl io "$UDID" screenshot --display="$display" "$shot" >/dev/null 2>&1 || continue
    if [ "$(stat -f %z "$shot")" -gt 1000000 ]; then echo "$screen"; return; fi
  done
}
wait_for_screen() {
  [ "$(lit_screen)" = "$1" ] && return
  echo "$2 Waiting…"
  until [ "$(lit_screen)" = "$1" ]; do sleep 3; done
  sleep 5  # let the system finish moving to the other screen
}

boot
if [ "$FRESH" = 1 ]; then
  xcrun simctl spawn "$UDID" defaults write -g AppleLanguages -array tr
  xcrun simctl spawn "$UDID" defaults write -g AppleLocale tr_TR
  if [ "$DEVICE_KIND" = ipad ]; then
    xcrun simctl spawn "$UDID" defaults write com.apple.springboard SBMedusaMultitaskingEnabled -bool false
  fi
  xcrun simctl shutdown "$UDID"
  boot
fi

xcrun simctl ui "$UDID" appearance light 2>/dev/null || true  # not on watchOS
xcrun simctl status_bar "$UDID" override --time 9:41 \
  --batteryState discharging --batteryLevel 100 \
  --cellularMode active --cellularBars 4 --dataNetwork wifi --wifiMode active --wifiBars 3 2>/dev/null \
  || xcrun simctl status_bar "$UDID" override --time 9:41 || true

if [ "$DEVICE_KIND" = watch ]; then
  xcodebuild build -project "$PROJECT" -scheme LugatWatch \
    -destination "platform=watchOS Simulator,id=$UDID" \
    -derivedDataPath "$WORK/dd-watch" >"$WORK/watch-build.log" 2>&1 \
    || { tail -20 "$WORK/watch-build.log"; exit 1; }
  APP="$(find "$WORK/dd-watch/Build/Products" -name LugatWatch.app -maxdepth 2 | head -1)"
  xcrun simctl install "$UDID" "$APP"
  BUNDLE="$(plutil -extract CFBundleIdentifier raw "$APP/Info.plist")"
  xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BUNDLE" >/dev/null
  sleep 6
  xcrun simctl io "$UDID" screenshot "$OUT/01-ana-sayfa.png" >/dev/null
  # Debug builds open a word given as -openWord (simctl openurl fails on watchOS).
  xcrun simctl terminate "$UDID" "$BUNDLE" 2>/dev/null || true
  xcrun simctl launch "$UDID" "$BUNDLE" -openWord "gönül" >/dev/null
  sleep 6
  xcrun simctl io "$UDID" screenshot "$OUT/02-madde.png" >/dev/null
elif [ "$DEVICE_KIND" = duo ]; then
  wait_for_screen outer "Close the iPhone Duo \"$SIM_NAME\" (hinge closed)."
  ui_shots "$OUT/outer"
  wait_for_screen inner "Now open the iPhone Duo \"$SIM_NAME\" flat (hinge open)."
  ui_shots "$OUT/inner"
  # XCUIScreen returns the inner panel as it is mounted, portrait (2006×2852),
  # with an EXIF orientation that turns it upright. Not every uploader reads
  # that tag, so bake it in: BMP has no orientation, and converting to it
  # applies the tag to the pixels. Then size it to the store's 2853×2007.
  for f in "$OUT/inner"/*.png; do
    sips -s format bmp "$f" --out "$f.bmp" >/dev/null
    sips -s format png "$f.bmp" --out "$f" >/dev/null
    rm "$f.bmp"
    sips -z 2007 2853 -m "/System/Library/ColorSync/Profiles/sRGB Profile.icc" "$f" >/dev/null
  done
else
  ui_shots "$OUT"
fi

echo "Saved to $OUT:"
find "$OUT" -name '*.png' | sort | while read -r f; do
  echo "  ${f#"$OUT"/}  $(sips -g pixelWidth -g pixelHeight "$f" | awk '/pixel/ {printf "%s ", $2}')"
done
