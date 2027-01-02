# GMMediaPipe

[Google MediaPipe Tasks](https://ai.google.dev/edge/mediapipe/solutions/guide) for GameMaker: hand landmarks and
gestures, body pose, face landmarks with blendshapes, face and object detection, and image segmentation. Everything runs
on the player's device; no picture leaves it. Every function starts with `mediapipe_`.

![Be the dragon: the dragon turns, smiles and breathes fire when the player's face beside it does](docs/pictures/dragon.jpg)

The player in the picture is a 3D character that the demo draws, so the demo needs no camera. MediaPipe finds her hands, face and body
like a real person's; with GMCamera the dragon follows you. Five more pages use her: magic in the hands, fruit cut with the
fingertips, a giant robot that copies the body, a room that turns into a reef, and things on a table that come alive.

| Task (`MediaPipeTask`) | Gives | Model of the demo |
|---|---|---|
| `HandLandmarker` | 21 landmarks per hand, also in metres, left / right | hand_landmarker.task, 7.8 MB |
| `GestureRecognizer` | the same plus a gesture: Closed_Fist, Open_Palm, Pointing_Up, Thumb_Up, Thumb_Down, Victory, ILoveYou | gesture_recognizer.task, 8.4 MB |
| `PoseLandmarker` | 33 landmarks per body, also in metres, optional body mask | pose_landmarker_lite.task, 5.8 MB |
| `FaceLandmarker` | 478 landmarks per face, optional 52 blendshapes and head matrix | face_landmarker.task, 3.8 MB |
| `FaceDetector` | a box and 6 keypoints per face | blaze_face_short_range.tflite, 0.2 MB |
| `ObjectDetector` | boxes with names (80 everyday things) | efficientdet_lite2_int8.tflite, 7.5 MB |
| `ImageSegmenter` | one mask per class: person, or hair / skin / clothes... | selfie_segmenter.tflite, 0.25 MB |

- **Pictures in:** a buffer (RGBA, BGRA, RGB, grey, NV12, NV21, I420, YUY2), a surface, a sprite, or the
  GMCamera extension natively, without any copy through GML.
- **Two modes:** Image (the call returns the result) and Live (frames go to a worker thread, a listener gets the
  results; when frames come too fast only the newest one waits).
- **Results out:** landmarks, boxes and blendshapes into a buffer of 32-bit floats, or as arrays; masks into a buffer or
  a surface.
- **The player as a controller** ([docs/BODY_INPUT.md](docs/BODY_INPUT.md)): face actions (smile, blink, nod...) as buttons, a coarse
  look-at-the-screen pointer, and walking on the spot with jump and crouch. GML on top of the landmarks, with a small game each.

## When to use it

**A good choice for:**

- Games played with hands, face or body in front of a camera, with no picture leaving the device.
- Cutting the player out of the camera picture, or finding everyday things in a photo.

**Better with something else:**

- Quick, exact control: touch, mouse or gamepad is faster. On a Pixel 9 finding a hand took 49 ms for each picture.
- Small downloads: it adds 8 to 89 MB before the models (12 MB in web games), so GMSensors tilt control is much lighter.
- Only a camera picture or a QR code: use GMCamera, which needs no models.

## Status

2026-12-13, GameMaker runtime 2024.14.4.268. "Autotest" is the demo's own test: every function, all seven tasks and the
fourteen demo pages, on three photos ([docs/TESTING.md](docs/TESTING.md)).

| Platform | Built | Run |
|---|---|---|
| Windows x64 | yes | autotest **305 / 305** with the five new pages (2027-01-01); with GMCamera's test camera **306 / 306** |
| macOS arm64 | yes | autotest **305 / 305** with the five new pages (2027-01-01); with GMCamera's test cameras **311 / 311** (2026-12-13) |
| HTML5 | yes | autotest **300 / 300** with the five new pages (2027-01-02), headless Edge |
| iOS | yes: the whole app builds and links for a device (unsigned) | the demo's autotest passed on an iPhone 13 (iOS 27.2) on 2026-12-12 with **208** checks. **iPhone 13 (2026-12-22), with a person in front of the front camera:** the live part passed **11 / 11** (hand, pose and face found in GMCamera's pictures, 15-20 ms a picture; the face again from a GML copy). The full autotest with the face, gaze and walking part has not run on an iPhone |
| Android | yes: demo APK, arm64 and armv7 (debug key) | Android 15 emulator, arm64: autotest with GMCamera's test camera **286 / 286** on OpenGL ES 3.0, where the image segmenter can't run and is skipped (it passed on 3.1 on 2026-12-12). **Pixel 9 (2026-12-22), with a person in front of the front camera:** the live part of the self-test passed **11 / 11**: hand, pose and face found in GMCamera's pictures (pose and face in every picture, 43 and 35 ms a picture on the CPU; hand 49 ms), and the face again from a copy of the picture made in GML. The full autotest has not run on a real Android phone; the armv7 and x86_64 libraries have never run |
| Linux x64 | yes, on Ubuntu 22.04 | autotest **311 / 311** with the five new pages (2027-01-01) on Ubuntu 24.04, in a virtual machine without a graphics card; before the face, gaze and walking part also with GMCamera's test camera |

A real camera was tried by hand on an iPhone 13 (2026-12-13): the demo's pages work with it. On 2026-12-22 a person tried the live part of the self-test on a Pixel 9 and an iPhone 13 (`GMMEDIAPIPE_LIVE=1`, or `mp_android.ps1 -Live`): one hand, then head and shoulders, then the face, about 25 s each; only counts, scores and times are logged, no picture leaves the phone. The face actions' amounts moved (smile 0.29, blinks 0.3, a tilt) but were not checked against what the person did. The gaze calibration and walking on the spot have not been tried by a person. Never tested anywhere: the GPU delegate, several people in one picture, and GMCamera's hand-off in browsers
and on iOS.

## Quick start

```gml
// Create: one model, loaded on a worker thread
var _o = new MediaPipeOptions();
_o.mode = MediaPipeMode.Live;
task = mediapipe_task_create(MediaPipeTask.GestureRecognizer, "mediapipe/gesture_recognizer.task", _o, function(_info)
{
    if (!_info.success) show_debug_message(_info.error_message);
});
// this runs once per analysed frame, on the game's thread
mediapipe_task_set_listener(task, function(_info)
{
    if (!_info.success || _info.item_count == 0) exit;
    hand = mediapipe_result_array(_info.result, MediaPipeData.Landmarks);         // x, y, z, visibility, presence, ...
    gesture = mediapipe_result_get_category(_info.result, MediaPipeCategoryKind.Gesture, 0, 0).category_name;
    finger_x = hand[MEDIAPIPE_HAND_INDEX_TIP * MEDIAPIPE_LANDMARK_SIZE];          // 0..1 across the picture
});

// Step: give it pictures...
if (mediapipe_task_is_ready(task)) mediapipe_submit_surface(task, my_surface);
// ...or, once, a camera of the GMCamera extension: no Step code at all
mediapipe_task_set_camera(task, camera);

// Clean Up
mediapipe_task_destroy(task);
```

One picture, straight away: create the task without options (Image mode), then

```gml
var _result = mediapipe_detect_sprite(task, spr_photo);      // blocks; < 0: a MediaPipeStatus, see mediapipe_last_error()
var _info = mediapipe_result_get_info(_result);              // item_count, mask_count...
```

Wait for `mediapipe_task_is_ready()` (or the callback) before the first picture: models load in 0.1 to 2 seconds.

## Adding it to a game

1. Copy `extensions/GMMediaPipe`, `extensions/ExtensionCore`, and the scripts `GMMediaPipe_API`, `GMMediaPipe_Tools`,
   `GMMediaPipe_web`, `ExtensionCore_api` and `ExtensionCore_exports`.
2. `python tools/fetch_mediapipe.py` downloads what is not in this repository: Google's library, the browser files and
   the models, each checked against a SHA-256. `--list` shows every model.
3. **Ship only the models your tasks use**, as included files. A model can also be downloaded by the game: pass its full
   path, or `mediapipe_task_create_from_buffer()`.
4. Game Options: Android minimum SDK **24** or newer; iOS 15 or newer.

What it adds to a game, without models:

| Platform | Added | What it is |
|---|---|---|
| Windows | 28 MB (about 9 MB zipped) | libmediapipe.dll |
| macOS | 89 MB | libmediapipe.dylib |
| Linux | 32 MB | libmediapipe.so |
| Android | 11 MB arm64, 8 MB armv7, 13 MB x86_64 | Google's Maven package `tasks-vision:0.10.33` |
| iOS | 13 MB | GMMediaPipeTasks.framework |
| HTML5 | 12 MB, loaded only when the first task is made | `datafiles/mediapipe/web` (its Copy To is HTML5 only) |

## What to know

- **Coordinates** are 0..1 across the picture **as you gave it**. `rotation` (0, 90, 180, 270) says how far to turn the
  picture clockwise to make it upright; `mediapipe_orient()` turns landmarks the same way for drawing, and flips them for a
  selfie view. World landmarks and the head matrix are always upright.
- **A result is a handle.** Each task keeps its newest 8; read it in the listener, or copy it.
- **Live mode tracks** between frames: faster and steadier than Image mode. `MediaPipeSmoother` (GMMediaPipe_Tools)
  steadies a cursor further.
- **Left and right hand** are right for a picture that is *not* mirrored.
- `visibility` and `presence` (0..1) mean something for the pose only; for hands and faces both are 1. In browsers MediaPipe
  gives no presence: it is 1 there.
- **Masks** have the size of the picture, except when a side is not a multiple of 4: then they are up to 3 pixels bigger.
  Use `mask_width` and `mask_height`.
- The GPU delegate exists on Android, iOS and in browsers, and is untested here. The CPU is the default and runs
  everywhere.
- **Android: the image segmenter needs OpenGL ES 3.1** (phones since about 2014-2016), with the CPU delegate too: MediaPipe makes
  the mask with a compute shader. On an older device that task's callback says `NotSupported`; the six other tasks and the pose's own mask
  work with 3.0. Android's emulator on a Mac with `-gpu host` offers only 3.0; with `-gpu swangle` it offers 3.1.
- **Android APKs get Google's library for x86 and x86_64 too**, also when the game is built for ARM only (16 and 13 MB more). A
  Play Store bundle (AAB) delivers only the phone's own.
- **Linux:** Google's library needs `libEGL.so.1` and `libGLESv2.so.2`, which every desktop Linux has (Mesa). GameMaker ships
  included files in lower case there; a model path with capitals is found all the same.
- **Intel Macs:** Google ships the library for Apple silicon only. `mediapipe_get_availability()` answers `NotSupported`.
- **Faster object detection:** `object_detector_lite0_int8` (4.6 MB) takes half the time but finds less: in the demo's
  photo it misses both dogs, Lite2 finds them.

### Speed

Average per 640-pixel picture on the CPU, from the autotest (Image mode):

| | hand | gesture | pose lite | face | face box | objects (Lite2) | person mask |
|---|---|---|---|---|---|---|---|
| Mac mini, Apple silicon | 27 ms | 26 ms | 23 ms | 12 ms | 2 ms | 45 ms | 4 ms |
| Windows PC, busy with other work | 64 ms | 56 ms | 74 ms | 44 ms | 5 ms | 295 ms | 9 ms |

Browsers and phones have not been measured properly: the browser test ran on software rendering on a busy PC.

## Privacy: why version 0.10.33

Google's official builds from **0.10.35** on report usage to Google (a "clearcut" logger inside the library;
[mediapipe#6291](https://github.com/google-ai-edge/mediapipe/issues/6291)). This extension uses 0.10.33 everywhere, the
last version without it on Windows, macOS, Linux, iOS and browsers (checked by searching the files for its addresses).

On **Android 0.10.33 already has** such a logger, in Google's datatransport library. The extension removes that library's
sending part (`TransportBackendDiscovery`) from the merged manifest, so it has nowhere to send. That step was checked in
the built APK's manifest, not by watching a phone's traffic. Don't raise the version without looking at this again.

## Models and licences

GMMediaPipe: free to use, also in games you sell. Your game's credits must say "Uses GMMediaPipe by Kaguva". See [LICENSE](LICENSE).
MediaPipe and **all the models below are Apache 2.0** (read in Google's model cards, and on
Google's `litert-community` pages for the gesture and object models). A game that ships them has to include the
[Apache licence text](source/GMMediaPipe_gml/extensions/GMMediaPipe/source/third_party/mediapipe/LICENSE) in its credits.

| Name in fetch_mediapipe.py | Size | For |
|---|---|---|
| `hand_landmarker` | 7.8 MB | HandLandmarker |
| `gesture_recognizer` | 8.4 MB | GestureRecognizer |
| `pose_landmarker_lite`, `pose_landmarker_full` | 5.8, 9.4 MB | PoseLandmarker |
| `face_landmarker` | 3.8 MB | FaceLandmarker |
| `face_detector` | 0.2 MB | FaceDetector, faces up to about 2 m |
| `object_detector_lite0_int8`, `_lite0`, `_lite2_int8`, `_lite2` | 4.6, 7.3, 7.5, 12.1 MB | ObjectDetector |
| `selfie_segmenter`, `selfie_segmenter_landscape` | 0.25 MB | ImageSegmenter: person |
| `selfie_multiclass` | 16.4 MB | ImageSegmenter: background, hair, body skin, face skin, clothes, others |

Google's cards set limits on use: not for surveillance or recognising who somebody is, and not for decisions about human
life. The results are estimates and work less well for some people and lighting; let players play without the camera too.
Other models made for MediaPipe Tasks (your own gestures or objects, with MediaPipe Model Maker) load the same way.

## How it works on each platform

One C++ core (tasks, threads, pictures, results) and one engine per platform on Google's **official 0.10.33 builds**:

| Platform | Engine | Google's part |
|---|---|---|
| Windows, macOS, Linux | `src/desktop/engine_capi.cpp` | the C library inside the Python package on PyPI, opened at run time |
| Android | `src/android/engine_android.cpp` + `GMMediaPipeEngine.java` | `com.google.mediapipe:tasks-vision`, fetched by Gradle |
| iOS | `src/ios/engine_ios.mm` | the CocoaPods libraries, linked once into a dynamic framework (no CocoaPods in the game) |
| HTML5 | `GMMediaPipe.js` | `@mediapipe/tasks-vision` from npm; Live tasks run in a Web Worker |

**Why this for desktop.** Google publishes no C++ package for desktop, but its Python wheels carry a library with the plain C
API of MediaPipe Tasks: the same models and code as on phones, no Python needed. The other ways were worse: building
MediaPipe with Bazel (hours per platform, a fragile build, the same result), or running the models with ONNX Runtime or
TFLite (smaller, 5 to 15 MB, but then the detection, cropping, tracking and face-matrix code around the models has to be
written again, for each task, and would give other results than on phones). If Google drops the C API, the Bazel build is the way on.

**Faults of MediaPipe 0.10.33 that the core works around**, so every platform behaves the same:

- Its rotation option finds hardly any sideways bodies and squeezes rotated masks: the core turns pictures upright first
  and turns the results back.
- Masks break when a picture's side is not a multiple of 4 (the desktop library ends the whole program, browsers abort the
  task, iOS gives a wrong mask): the core stretches such pictures by up to 3 pixels.
- Its category mask is slow (0.9 s) and the wrong way round for the selfie model: the core makes it from the confidence masks.

## Building

| What | Command |
|---|---|
| Generated code, after changing `spec.gmidl` | `bash tools/extgen.sh` (extgen runs on the Mac), then `python tools/gen_project.py` |
| Windows DLL | `tools/windows/mp_build.ps1` |
| macOS library, demo and autotest | `bash tools/mac/mp_run_mac.sh` |
| Android libraries | `tools/windows/mp_android_libs.ps1 -Ndk <NDK r27+>` |
| Demo APK | `tools/windows/mp_android.ps1` |
| iOS framework, then the whole app unsigned | `bash tools/mac/mp_ios_framework.sh`, `bash tools/mac/mp_ios_build.sh` |
| Linux library | `bash tools/linux/mp_linux.sh`, on Linux |

The library binaries are not in git. Tests: [docs/TESTING.md](docs/TESTING.md). Pictures: [docs/CREDITS.md](docs/CREDITS.md).
The full reference is the commented [spec.gmidl](source/GMMediaPipe_gml/extensions/GMMediaPipe/source/spec.gmidl).

## Support

GMMediaPipe is free, also in games that you sell (see the licence). If it helps your game, you can support Kaguva
on Ko-fi: https://ko-fi.com/kaguva. Tips pay for new extensions and test devices. They are never required.
