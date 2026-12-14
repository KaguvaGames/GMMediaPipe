#!/bin/bash
# Links GMMediaPipeTasks.xcframework (a dynamic framework) from Google's static MediaPipe libraries for iOS, so that a
# GameMaker game needs no CocoaPods and no linker flags. Run on a Mac:
#     bash tools/mac/mp_ios_framework.sh [folder with Google's files]      (default ~/sdks/mediapipe-0.10.33/frameworks)
# The folder holds the contents of the two pods MediaPipeTasksVision and MediaPipeTasksCommon 0.10.33
# (tools/fetch_mediapipe.py --ios downloads and checks them). Result: <extension>/iOSSourceFromMac/GMMediaPipeTasks.zip
set -eu
ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
IN="${1:-$HOME/sdks/mediapipe-0.10.33/frameworks}"
OUT="${TMPDIR:-/tmp}/gmmediapipe_ios_framework"
NAME=GMMediaPipeTasks
rm -rf "$OUT"; mkdir -p "$OUT"
# only the Objective-C classes are visible from outside: nothing can clash with another extension's protobuf or TFLite
printf '%s\n' '_OBJC_CLASS_$_MPP*' '_OBJC_METACLASS_$_MPP*' '_MPP*' > "$OUT/exports.txt"

link() {  # sdk, arch, target, slice of Google's xcframeworks, graph library, result
    local sdk=$1 arch=$2 target=$3 slice=$4 graph=$5 to=$6
    local v="$IN/MediaPipeTasksVision.xcframework/$slice/MediaPipeTasksVision.framework"
    local c="$IN/MediaPipeTasksCommon.xcframework/$slice/MediaPipeTasksCommon.framework"
    xcrun --sdk "$sdk" clang++ -dynamiclib -arch "$arch" -target "$target" -isysroot "$(xcrun --sdk "$sdk" --show-sdk-path)" \
        -O2 -std=c++17 "$ROOT/tools/mac/mp_ios_memory.cpp" \
        -Wl,-ObjC -Wl,-force_load,"$IN/graph_libraries/$graph" "$v/MediaPipeTasksVision" "$c/MediaPipeTasksCommon" \
        -Wl,-dead_strip -Wl,-exported_symbols_list,"$OUT/exports.txt" -install_name "@rpath/$NAME.framework/$NAME" \
        -framework Foundation -framework UIKit -framework Accelerate -framework CoreMedia -framework AssetsLibrary -framework CoreFoundation \
        -framework CoreGraphics -framework CoreImage -framework QuartzCore -framework AVFoundation -framework CoreVideo -framework Metal \
        -framework OpenGLES -lc++ -o "$to" 2> "$to.log" || { grep -v "^ld: warning" "$to.log" | head -30; exit 1; }
    xcrun strip -x "$to"
}
bundle() {  # folder, binary, platform name
    local f="$1/$NAME.framework"
    mkdir -p "$f"; mv "$2" "$f/$NAME"
    cp "$ROOT/source/GMMediaPipe_gml/extensions/GMMediaPipe/source/third_party/mediapipe/LICENSE" "$f/LICENSE"
    cat > "$f/Info.plist" <<P
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleDevelopmentRegion</key><string>en</string>
<key>CFBundleExecutable</key><string>$NAME</string>
<key>CFBundleIdentifier</key><string>com.gamemaker.$NAME</string>
<key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
<key>CFBundleName</key><string>$NAME</string>
<key>CFBundlePackageType</key><string>FMWK</string>
<key>CFBundleShortVersionString</key><string>0.10.33</string>
<key>CFBundleVersion</key><string>1</string>
<key>CFBundleSupportedPlatforms</key><array><string>$3</string></array>
<key>MinimumOSVersion</key><string>15.0</string>
</dict></plist>
P
    plutil -convert binary1 "$f/Info.plist"
}
echo "== device"
link iphoneos arm64 arm64-apple-ios15.0 ios-arm64 libMediaPipeTasksCommon_device_graph.a "$OUT/device"
bundle "$OUT/ios" "$OUT/device" iPhoneOS
echo "== simulator"
for a in arm64 x86_64; do
    link iphonesimulator $a $a-apple-ios15.0-simulator ios-arm64_x86_64-simulator libMediaPipeTasksCommon_simulator_graph.a "$OUT/sim_$a"
done
lipo -create "$OUT/sim_arm64" "$OUT/sim_x86_64" -output "$OUT/sim"
bundle "$OUT/simulator" "$OUT/sim" iPhoneSimulator
codesign -s - -f "$OUT/simulator/$NAME.framework" 2>/dev/null
xcodebuild -create-xcframework -framework "$OUT/ios/$NAME.framework" -framework "$OUT/simulator/$NAME.framework" -output "$OUT/$NAME.xcframework" > /dev/null
Z="$ROOT/source/GMMediaPipe_gml/extensions/GMMediaPipe/iOSSourceFromMac/$NAME.zip"
mkdir -p "$(dirname "$Z")"; rm -f "$Z"
(cd "$OUT" && zip -qry "$Z" "$NAME.xcframework")
ls -la "$Z" "$OUT/ios/$NAME.framework/$NAME" "$OUT/simulator/$NAME.framework/$NAME"
