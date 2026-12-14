set(SRC_DIR ${CMAKE_CURRENT_LIST_DIR})

# =============================================================================
# GameMaker iOS integration (optional)
# =============================================================================
set(EXT_GM_XCODEPROJ_OVERRIDE "/ABS/PATH/TO/GAME.xcodeproj" CACHE STRING "" FORCE)
set(EXT_GM_APP_TARGET_OVERRIDE "" CACHE STRING "" FORCE)

# =============================================================================
# Public headers for Apple XCFramework packaging
# =============================================================================
set(EXT_PUBLIC_HEADERS_IOS
    "${CMAKE_SOURCE_DIR}/src/ios/${PROJECT_NAME}_ios.h;${CMAKE_SOURCE_DIR}/code_gen/ios/${PROJECT_NAME}Internal_ios.h"
    CACHE STRING "Semicolon-separated list of public headers to embed in the iOS xcframework")

set(EXT_PUBLIC_HEADERS_TVOS
    "${CMAKE_SOURCE_DIR}/src/tvos/${PROJECT_NAME}_tvos.h;${CMAKE_SOURCE_DIR}/code_gen/tvos/${PROJECT_NAME}Internal_tvos.h"
    CACHE STRING "Semicolon-separated list of public headers to embed in the tvOS xcframework")

# =============================================================================
# Sources
#  - src/native: the generated GML interface; src/core: tasks, threads, results, pixels. The same everywhere.
#  - one engine per platform, the only part that talks to MediaPipe:
#      Windows, macOS, Linux: desktop/engine_capi.cpp (C API, the library is loaded at run time)
#      Android: android/engine_android.cpp (JNI -> AndroidSource/Java/GMMediaPipeEngine.java -> tasks-vision)
#      iOS: ios/engine_ios.mm (MediaPipeTasksVision, Objective-C)
# =============================================================================
file(GLOB TARGET_SRCS CONFIGURE_DEPENDS "${SRC_DIR}/native/*.cpp" "${SRC_DIR}/core/*.cpp")

if(ANDROID)
  list(APPEND TARGET_SRCS "${SRC_DIR}/android/engine_android.cpp")
  # Devices with 16 KB memory pages (required by Google Play): NDK r28 aligns by default, r27 needs this
  target_link_options(${PROJECT_NAME} PRIVATE "-Wl,-z,max-page-size=16384")
  target_link_libraries(${PROJECT_NAME} PRIVATE android)
elseif(APPLE AND CMAKE_OSX_SYSROOT MATCHES "iphone")
  file(GLOB _IOS_SRCS CONFIGURE_DEPENDS "${SRC_DIR}/ios/*.mm")
  list(APPEND TARGET_SRCS ${_IOS_SRCS})
  # MediaPipe's own headers; its classes come with the app (GMMediaPipeTasks.framework), nothing is linked here
  target_include_directories(${PROJECT_NAME} SYSTEM PRIVATE "${CMAKE_SOURCE_DIR}/third_party/mediapipe/include_ios"
      "${CMAKE_SOURCE_DIR}/third_party/mediapipe/include_ios/MediaPipeTasksVision")
else()
  list(APPEND TARGET_SRCS "${SRC_DIR}/desktop/engine_capi.cpp")
  if(UNIX AND NOT APPLE)
    find_package(Threads REQUIRED)
    target_link_libraries(${PROJECT_NAME} PRIVATE Threads::Threads ${CMAKE_DL_LIBS})
  endif()
endif()

target_sources(${PROJECT_NAME} PRIVATE ${TARGET_SRCS})
target_include_directories(${PROJECT_NAME} PRIVATE "${SRC_DIR}" "${SRC_DIR}/native" "${SRC_DIR}/core")
