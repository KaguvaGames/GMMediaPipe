#!/bin/bash
# Tests the iOS engine in the simulator, without GameMaker. After tools/mac/mp_ios_framework.sh, on an Apple silicon Mac:
#     bash tools/mac/ios_engine_test/run.sh
# Makes a simulator of its own (gmmediapipe_test_sim) and deletes it at the end.
set -u
ROOT="$(cd "$(dirname "$0")/../../.." && pwd)"
SRC="$ROOT/source/GMMediaPipe_gml/extensions/GMMediaPipe/source"
TP="$SRC/third_party"
OUT="${TMPDIR:-/tmp}/gmmediapipe_ios_test"
rm -rf "$OUT"; mkdir -p "$OUT"
(cd "$OUT" && unzip -q "$SRC/../iOSSourceFromMac/GMMediaPipeTasks.zip")
FW="$(dirname "$(find "$OUT/GMMediaPipeTasks.xcframework" -path "*simulator*" -name "GMMediaPipeTasks.framework")")"
xcrun --sdk iphonesimulator clang++ -std=c++17 -O2 -fobjc-arc -target arm64-apple-ios15.0-simulator \
    -I "$SRC/src" -I "$SRC/src/core" -isystem "$TP/gmcamera" -isystem "$TP/mediapipe/include_ios" -isystem "$TP/mediapipe/include_ios/MediaPipeTasksVision" \
    "$ROOT/tools/mac/ios_engine_test/main.mm" "$SRC/src/ios/engine_ios.mm" "$SRC"/src/core/*.cpp \
    -F "$FW" -framework GMMediaPipeTasks -framework Foundation -framework UIKit -framework CoreGraphics -framework ImageIO -framework CoreVideo \
    -Wl,-rpath,"$FW" -o "$OUT/test" || exit 1
codesign -s - -f "$OUT/test" 2>/dev/null
RUNTIME=$(xcrun simctl list runtimes | grep -oE 'com\.apple\.CoreSimulator\.SimRuntime\.iOS-[0-9-]+$' | tail -1)
DEVICE=$(xcrun simctl create gmmediapipe_test_sim "iPhone 17e" "$RUNTIME") || exit 1
xcrun simctl boot "$DEVICE" && xcrun simctl bootstatus "$DEVICE" > /dev/null
xcrun simctl spawn "$DEVICE" "$OUT/test" "$ROOT/source/GMMediaPipe_gml/datafiles/mediapipe" "$ROOT/tools/art" 2> "$OUT/stderr.txt"
echo "exit $?"
tail -5 "$OUT/stderr.txt"
xcrun simctl shutdown "$DEVICE"; xcrun simctl delete "$DEVICE"
