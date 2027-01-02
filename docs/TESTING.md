# Testing

The demo tests itself with three still pictures and made-up players, so it needs no camera: 305 checks on Windows and macOS (fewer in a browser, more on Linux, where names with capitals are tested too) over every function, all seven tasks, all
picture formats, the four rotations, bad arguments, bad models, live frames, and then every demo page. It prints
`PASS` / `FAIL` lines and `done RESULT=...`.

| Where | How |
|---|---|
| In the IDE | run the demo and choose **Self-test** |
| Windows | `tools/windows/mp_task.ps1` on a PC with somebody logged in (environment variable `GMMEDIAPIPE_AUTOTEST=1`) |
| macOS | `bash tools/mac/mp_run_mac.sh` |
| Linux | start the game with `GMMEDIAPIPE_AUTOTEST=1`; the log is `~/.config/GMMediaPipe/gmmediapipe_autotest_log.txt` |
| HTML5 | `bash tools/web/run_web.sh <folder>`: builds, then headless Edge. `EDGE_HOST=<ssh name>` runs Edge on another PC |
| iOS engine | `bash tools/mac/ios_engine_test/run.sh`: the C++ core and the iOS engine in the simulator, without GameMaker |
| Android | `tools/windows/mp_android.ps1` builds the APK; choose **Self-test** in its menu and read `adb logcat -s yoyo`. With `-Autotest` the APK runs the whole autotest by itself when it opens |
| Android emulator | the `-Autotest` APK. The image segmenter needs OpenGL ES 3.1: start the emulator with `-gpu swangle`. With 3.0 (`-gpu host` on a Mac) its checks are skipped: 286 checks with GMCamera's test camera |
| With GMCamera | `python tools/with_gmcamera.py <copy of this repository> <GMCamera>`, then the same autotest: its test camera feeds a task natively |

## Not tested by the autotest

- A real camera, and therefore how steady the results feel, whether the press levels of the face actions suit real faces, and how far off
  the gaze is for a person (docs/BODY_INPUT.md has what was measured with painted eyes).
- The GPU delegate.
- Several people at once (the pictures have one).
- The models the demo does not ship.
