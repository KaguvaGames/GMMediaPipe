#!/bin/bash
# Builds GMMediaPipe.xcframework and links the whole demo app with it, without signing:
#     bash tools/mac/mp_ios_build.sh [work folder] [iphoneos|iphonesimulator]
# Needs iOSSourceFromMac/GMMediaPipeTasks.zip (tools/mac/mp_ios_framework.sh). It proves the app builds, links and
# carries both frameworks; it runs nothing (the Mac's iOS 27 simulator refuses GameMaker 2024.14 apps: "UIScene life
# cycle is required"). The engine itself runs in the simulator with tools/mac/ios_engine_test/run.sh.
set -u
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
WORK="${1:-/tmp/gmx_gmmediapipe_ios}"
SDK="${2:-iphoneos}"
export PATH="$HOME/tools/bin:$PATH"
RT=$(ls -d /Users/Shared/GameMakerStudio2/Cache/runtimes/runtime-* | sort -V | tail -1)
IGOR="$RT/bin/igor/osx/arm64/Igor"
UF=$(dirname "$(ls -t "$HOME/Library/Application Support/GameMakerStudio2"/*/licence.plist | head -1)")
OUT="$WORK/out"
rm -rf "$WORK"; mkdir -p "$WORK/proj" "$OUT"

echo "== xcframework"
EXT="$ROOT/source/GMMediaPipe_gml/extensions/GMMediaPipe/source"
(cd "$EXT" && cmake --preset ios-xcframework-native-release > "$OUT/cmake.log" 2>&1 \
    && cmake --build out/build/ios-xcframework-native-release --config Release --target package_ios_xcframework >> "$OUT/cmake.log" 2>&1) \
    || { echo "XCFRAMEWORK BUILD FAILED"; grep -E "error" "$OUT/cmake.log" | head -20; exit 1; }
grep -E "warning:" "$OUT/cmake.log" | grep -v "has no symbols" | sort -u | head -10

echo "== igor ($(basename "$RT"))"
# build a copy of the project, never the repo folder (Igor writes beside it)
cp -R "$ROOT/source/GMMediaPipe_gml/." "$WORK/proj/"
rm -rf "$WORK/proj/extensions/GMMediaPipe/source/out"
(cd "$WORK" && "$IGOR" -j=8 "--project=$WORK/proj/GMMediaPipe.yyp" --config=Default "--rp=$RT" "--uf=$UF" \
    "--cache=$WORK/cache" "--temp=$WORK/temp" "--of=$WORK/bin/game.ios" "--tf=$WORK/bin/GMMediaPipe.ipa" -r=VM -- ios Package \
    > "$OUT/igor.log" 2>&1)
XP="$WORK/bin/GMMediaPipe"
[ -d "$XP/GMMediaPipe.xcodeproj" ] || { echo "IGOR MADE NO XCODE PROJECT"; grep -iE "error" "$OUT/igor.log" | head -20; exit 1; }
# Igor leaves Fw/ empty when it runs on the Mac itself (the IDE unzips the framework when it builds remotely)
for z in GMMediaPipe GMMediaPipeTasks; do unzip -q -o "$WORK/proj/extensions/GMMediaPipe/iOSSourceFromMac/$z.zip" -d "$XP/Fw"; done

echo "== xcodebuild ($SDK, no signing)"
[ "$SDK" = iphoneos ] && DEST="generic/platform=iOS" || DEST="generic/platform=iOS Simulator"
(cd "$XP" && xcodebuild -project GMMediaPipe.xcodeproj -scheme GMMediaPipe -configuration Release -sdk "$SDK" \
    -destination "$DEST" -derivedDataPath "$WORK/dd" CODE_SIGNING_ALLOWED=NO \
    IPHONEOS_DEPLOYMENT_TARGET=15.0 build > "$OUT/xcodebuild.log" 2>&1)
if ! grep -q "BUILD SUCCEEDED" "$OUT/xcodebuild.log"; then
    echo "XCODEBUILD FAILED"; grep -E "error:|Undefined symbols|referenced from" "$OUT/xcodebuild.log" | sort -u | head -30; exit 1
fi
APP="$WORK/dd/Build/Products/Release-$SDK/GMMediaPipe.app"
echo "build ok: $APP"
lipo -info "$APP/GMMediaPipe"
echo "mediapipe functions in the app: $(nm "$APP/GMMediaPipe" 2>/dev/null | grep -c '__EXT_NATIVE__mediapipe_')"
otool -L "$APP/GMMediaPipe" | grep GMMediaPipeTasks
ls -la "$APP/Frameworks"; ls -la "$APP/GMMediaPipe"
find "$APP" -iname "*.task" -o -iname "*.tflite" | sed 's|.*/GMMediaPipe.app/||'
du -sh "$APP"
