#!/bin/bash
# Builds libGMMediaPipe.so. Run it on Linux x64, inside this repository, after tools/fetch_mediapipe.py:
#   bash tools/linux/mp_linux.sh            needs clang, cmake and ninja
# The library lands in the extension's folder. Build on the oldest system the game must run on (Ubuntu 22.04 was used).
set -e
cd "$(dirname "$0")/../../source/GMMediaPipe_gml/extensions/GMMediaPipe/source"
cmake --preset linux-clang-x64-release
cmake --build --preset linux-clang-x64-release -j "${JOBS:-2}"
ls -la ../libGMMediaPipe.so
