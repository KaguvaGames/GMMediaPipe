"""Downloads what this repository does not hold: Google's MediaPipe library, its browser files and the models.
Every file is checked against a SHA-256. Python 3.8+, nothing to install.

    python tools/fetch_mediapipe.py                     the desktop library, the browser files and the demo's models
    python tools/fetch_mediapipe.py --models pose_landmarker_full selfie_multiclass      only these models, beside the demo's
    python tools/fetch_mediapipe.py --list              every model with its size
    python tools/fetch_mediapipe.py --ios <folder>      Google's iOS libraries, for tools/mac/mp_ios_framework.sh
Android needs nothing: Gradle downloads com.google.mediapipe:tasks-vision."""
import argparse, hashlib, io, json, os, sys, tarfile, urllib.request, zipfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
PROJECT = os.path.join(ROOT, "source", "GMMediaPipe_gml")
EXT = os.path.join(PROJECT, "extensions", "GMMediaPipe")
MODELS = os.path.join(PROJECT, "datafiles", "mediapipe")
VERSION = "0.10.33"  # later official builds send usage data to Google: see the README before changing this
BASE = "https://storage.googleapis.com/mediapipe-models/"

# name: (file, address, bytes, sha-256, used by the demo)
MODEL_LIST = {
    "hand_landmarker": ("hand_landmarker.task", "hand_landmarker/hand_landmarker/float16/1/hand_landmarker.task", 7819105, "fbc2a30080c3c557093b5ddfc334698132eb341044ccee322ccf8bcf3607cde1", True),
    "gesture_recognizer": ("gesture_recognizer.task", "gesture_recognizer/gesture_recognizer/float16/1/gesture_recognizer.task", 8373440, "97952348cf6a6a4915c2ea1496b4b37ebabc50cbbf80571435643c455f2b0482", True),
    "pose_landmarker_lite": ("pose_landmarker_lite.task", "pose_landmarker/pose_landmarker_lite/float16/1/pose_landmarker_lite.task", 5777746, "59929e1d1ee95287735ddd833b19cf4ac46d29bc7afddbbf6753c459690d574a", True),
    "pose_landmarker_full": ("pose_landmarker_full.task", "pose_landmarker/pose_landmarker_full/float16/1/pose_landmarker_full.task", 9398198, "5134a3aad27a58b93da0088d431f366da362b44e3ccfbe3462b3827a839011b1", False),
    "face_landmarker": ("face_landmarker.task", "face_landmarker/face_landmarker/float16/1/face_landmarker.task", 3758596, "64184e229b263107bc2b804c6625db1341ff2bb731874b0bcc2fe6544e0bc9ff", True),
    "face_detector": ("blaze_face_short_range.tflite", "face_detector/blaze_face_short_range/float16/1/blaze_face_short_range.tflite", 229746, "b4578f35940bf5a1a655214a1cce5cab13eba73c1297cd78e1a04c2380b0152f", True),
    "object_detector_lite2_int8": ("efficientdet_lite2_int8.tflite", "object_detector/efficientdet_lite2/int8/1/efficientdet_lite2.tflite", 7515971, "b3f50554cb0ea559e90328845f7d9ba4d13c8bff372914d24e06bc8bb72fa896", True),
    "object_detector_lite0_int8": ("efficientdet_lite0_int8.tflite", "object_detector/efficientdet_lite0/int8/1/efficientdet_lite0.tflite", 4602795, "0720bf247bd76e6594ea28fa9c6f7c5242be774818997dbbeffc4da460c723bb", False),
    "object_detector_lite0": ("efficientdet_lite0.tflite", "object_detector/efficientdet_lite0/float16/1/efficientdet_lite0.tflite", 7254339, "4b59100025bea1235a84c1038879a6cccc9f6c49f5e41144e91e74d99e780993", False),
    "object_detector_lite2": ("efficientdet_lite2.tflite", "object_detector/efficientdet_lite2/float16/1/efficientdet_lite2.tflite", 12138859, "5d4ebec1029bc9907aeadb9e7b4ac9cb1da6a19d01ad375210a9ae18ba173302", False),
    "selfie_segmenter": ("selfie_segmenter.tflite", "image_segmenter/selfie_segmenter/float16/1/selfie_segmenter.tflite", 249537, "191ac9529ae506ee0beefa6b2c945a172dab9d07d1e802a290a4e4038226658b", True),
    "selfie_segmenter_landscape": ("selfie_segmenter_landscape.tflite", "image_segmenter/selfie_segmenter_landscape/float16/1/selfie_segmenter_landscape.tflite", 250177, "490e9ea734313e0de10fa0cd9e3c6133e36ea4db2b7a49bde9ef019f72796b8e", False),
    "selfie_multiclass": ("selfie_multiclass_256x256.tflite", "image_segmenter/selfie_multiclass_256x256/float32/1/selfie_multiclass_256x256.tflite", 16371837, "c6748b1253a99067ef71f7e26ca71096cd449baefa8f101900ea23016507e0e0", False),
}

# the library inside Google's Python wheels: wheel's sha-256, our file
WHEELS = {
    "25c336c1697d51dddde99dd4568f2a22a1ac46f3f28f5a5bf583a4edf55a282d": "libmediapipe.dll",
    "f8dd00affe7d02479cb2e5af8ca5899d2618d6cbc316507a56d41cf62cdbc4d2": "libmediapipe.dylib",
    "410e796215d9eb2cf1fdd6aecbf416abab6e74a5eea5572f4b6da94658c764d9": "libmediapipe.so",
}
IOS = {
    "https://dl.google.com/cpdc/20260319-173539/MediaPipeTasksVision-0.10.33.tar.gz": "5ee3c4bfd15409dbead8b3f75daf0714325733b1b5784a396a46feaa8a399f2b",
    "https://dl.google.com/cpdc/20260319-173533/MediaPipeTasksCommon-0.10.33.tar.gz": "2f6f343e71a03fc258b1defa62144e6c3f31f62136c8433376acc470a3408b20",
}


def get(url):
    print("  " + url, flush=True)
    with urllib.request.urlopen(url, timeout=120) as r:
        return r.read()


def sha(data):
    return hashlib.sha256(data).hexdigest()


def save(path, data):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path + ".part", "wb") as f:
        f.write(data)
    os.replace(path + ".part", path)
    print("    -> %s (%d bytes)" % (os.path.relpath(path, ROOT), len(data)))


def models(names):
    for n in names:
        file, address, size, digest, _ = MODEL_LIST[n]
        path = os.path.join(MODELS, file)
        if os.path.exists(path) and sha(open(path, "rb").read()) == digest:
            print("  have", file)
            continue
        data = get(BASE + address)
        if sha(data) != digest:
            sys.exit("%s is not the file this repository was tested with (%d bytes, expected %d)" % (file, len(data), size))
        save(path, data)


def desktop():
    info = json.loads(get("https://pypi.org/pypi/mediapipe/%s/json" % VERSION))
    for u in info["urls"]:
        target = WHEELS.get(u["digests"]["sha256"])
        if not target or os.path.exists(os.path.join(EXT, target)):
            continue
        wheel = get(u["url"])
        if sha(wheel) != u["digests"]["sha256"]:
            sys.exit("damaged download: " + u["url"])
        with zipfile.ZipFile(io.BytesIO(wheel)) as z:
            inside = [n for n in z.namelist() if os.path.basename(n) == target]
            save(os.path.join(EXT, target), z.read(inside[0]))


def browser():
    """From the npm package @mediapipe/tasks-vision: only the SIMD build (every browser since 2021-2023 has it)"""
    folder = os.path.join(MODELS, "web")
    want = {"package/vision_bundle.mjs": "vision_bundle.js", "package/wasm/vision_wasm_internal.js": "vision_wasm_internal.js", "package/wasm/vision_wasm_internal.wasm": "vision_wasm_internal.wasm"}
    if all(os.path.exists(os.path.join(folder, f)) for f in want.values()):
        print("  have the browser files")
        return
    meta = json.loads(get("https://registry.npmjs.org/@mediapipe%%2ftasks-vision/%s" % VERSION))
    data = get(meta["dist"]["tarball"])
    if hashlib.sha1(data).hexdigest() != meta["dist"]["shasum"]:
        sys.exit("damaged download of @mediapipe/tasks-vision")
    with tarfile.open(fileobj=io.BytesIO(data)) as t:
        for name, target in want.items():
            content = t.extractfile(name).read()
            if target == "vision_bundle.js":  # .js, so that every web server sends the right type
                content = b"\n".join(l for l in content.split(b"\n") if not l.startswith(b"//# sourceMappingURL"))
            save(os.path.join(folder, target), content)


def ios(folder):
    for url, digest in IOS.items():
        data = get(url)
        if sha(data) != digest:
            sys.exit("damaged download: " + url)
        with tarfile.open(fileobj=io.BytesIO(data)) as t:
            for m in t.getmembers():
                parts = m.name.replace("\\", "/").split("/")
                if m.isfile() and ".." not in parts and "frameworks" in parts:
                    save(os.path.abspath(os.path.join(folder, *parts[parts.index("frameworks") + 1:])), t.extractfile(m).read())


p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
p.add_argument("--models", nargs="+", choices=sorted(MODEL_LIST), metavar="NAME")
p.add_argument("--list", action="store_true")
p.add_argument("--ios", metavar="FOLDER")
a = p.parse_args()
if a.list:
    for n, (file, _, size, _, demo) in MODEL_LIST.items():
        print("%-28s %6.2f MB  %-36s %s" % (n, size / 1e6, file, "demo" if demo else ""))
elif a.models:
    models(a.models)
elif a.ios:
    ios(a.ios)
else:
    desktop()
    browser()
    models([n for n, m in MODEL_LIST.items() if m[4]])
    print("done. New included files also need a line in the project: add them in the GameMaker IDE")
