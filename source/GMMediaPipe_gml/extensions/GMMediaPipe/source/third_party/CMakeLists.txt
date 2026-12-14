cmake_minimum_required(VERSION 3.18)

# =============================================================================
# third_party (headers only, nothing is compiled here)
#  - mediapipe/include: the C API headers of MediaPipe Tasks 0.10.33 (Apache 2.0), unchanged. The library itself
#    (libmediapipe.dll / .dylib / .so) is Google's own build, opened when the game first uses it; get it with
#    tools/fetch_mediapipe.py.
#  - gmcamera/gmcamera_frame.h: the GMCamera extension's native frame interface.
# =============================================================================
add_library(ext_third_party INTERFACE)
target_include_directories(ext_third_party SYSTEM INTERFACE
    "${CMAKE_CURRENT_LIST_DIR}/mediapipe/include" "${CMAKE_CURRENT_LIST_DIR}/gmcamera")
