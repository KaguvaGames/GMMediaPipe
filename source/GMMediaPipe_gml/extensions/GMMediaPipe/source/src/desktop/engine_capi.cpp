// The desktop engine: Google's official MediaPipe Tasks C library (libmediapipe.dll / .dylib / .so, the one inside the
// mediapipe 0.10.33 Python package). It is opened when the game first uses it, from the folder of this extension's own
// library, so a game without it still starts and mediapipe_get_availability() answers LibraryMissing.
#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#include <windows.h>
#else
#include <dlfcn.h>
#endif

#include "core/mp_types.h"

#include <algorithm>
#include <cmath>
#include <cstring>
#include <mutex>

// This order matters: some of these headers use others without including them
#include "mediapipe/tasks/c/core/common.h"
#include "mediapipe/tasks/c/core/mp_status.h"
#include "mediapipe/tasks/c/components/containers/category.h"
#include "mediapipe/tasks/c/components/containers/keypoint.h"
#include "mediapipe/tasks/c/components/containers/landmark.h"
#include "mediapipe/tasks/c/components/containers/matrix.h"
#include "mediapipe/tasks/c/components/containers/rect.h"
#include "mediapipe/tasks/c/components/containers/detection_result.h"
#include "mediapipe/tasks/c/vision/core/image_processing_options.h"
#include "mediapipe/tasks/c/vision/face_detector/face_detector.h"
#include "mediapipe/tasks/c/vision/face_landmarker/face_landmarker.h"
#include "mediapipe/tasks/c/vision/gesture_recognizer/gesture_recognizer.h"
#include "mediapipe/tasks/c/vision/hand_landmarker/hand_landmarker.h"
#include "mediapipe/tasks/c/vision/image_segmenter/image_segmenter.h"
#include "mediapipe/tasks/c/vision/object_detector/object_detector.h"
#include "mediapipe/tasks/c/vision/pose_landmarker/pose_landmarker.h"

namespace mpx
{
    namespace
    {
#define MPX_FUNCTIONS(X)                                                                                      \
    X(MpErrorFree) X(MpStringListFree) X(MpImageCreateFromUint8Data) X(MpImageGetWidth) X(MpImageGetHeight)   \
    X(MpImageIsContiguous) X(MpImageGetValueFloat32) X(MpImageDataFloat32) X(MpImageFree)                           \
    X(MpHandLandmarkerCreate) X(MpHandLandmarkerDetectImage) X(MpHandLandmarkerDetectForVideo)                \
    X(MpHandLandmarkerCloseResult) X(MpHandLandmarkerClose)                                                   \
    X(MpGestureRecognizerCreate) X(MpGestureRecognizerRecognizeImage) X(MpGestureRecognizerRecognizeForVideo) \
    X(MpGestureRecognizerCloseResult) X(MpGestureRecognizerClose)                                             \
    X(MpPoseLandmarkerCreate) X(MpPoseLandmarkerDetectImage) X(MpPoseLandmarkerDetectForVideo)                \
    X(MpPoseLandmarkerCloseResult) X(MpPoseLandmarkerClose)                                                   \
    X(MpFaceLandmarkerCreate) X(MpFaceLandmarkerDetectImage) X(MpFaceLandmarkerDetectForVideo)                \
    X(MpFaceLandmarkerCloseResult) X(MpFaceLandmarkerClose)                                                   \
    X(MpFaceDetectorCreate) X(MpFaceDetectorDetectImage) X(MpFaceDetectorDetectForVideo)                      \
    X(MpFaceDetectorCloseResult) X(MpFaceDetectorClose)                                                       \
    X(MpObjectDetectorCreate) X(MpObjectDetectorDetectImage) X(MpObjectDetectorDetectForVideo)                \
    X(MpObjectDetectorCloseResult) X(MpObjectDetectorClose)                                                   \
    X(MpImageSegmenterCreate) X(MpImageSegmenterSegmentImage) X(MpImageSegmenterSegmentForVideo)              \
    X(MpImageSegmenterCloseResult) X(MpImageSegmenterClose) X(MpImageSegmenterGetLabels)

        struct Api
        {
#define X(name) decltype(&::name) name = nullptr;
            MPX_FUNCTIONS(X)
#undef X
        };

        Api g_api;
        Error g_state;

#if defined(_WIN32)
        constexpr const char* kLibrary = "libmediapipe.dll";

        std::string utf8(const std::wstring& w)
        {
            const int n = WideCharToMultiByte(CP_UTF8, 0, w.data(), static_cast<int>(w.size()), nullptr, 0, nullptr, nullptr);
            std::string s(static_cast<std::size_t>(std::max(0, n)), '\0');
            WideCharToMultiByte(CP_UTF8, 0, w.data(), static_cast<int>(w.size()), &s[0], n, nullptr, nullptr);
            return s;
        }
        std::wstring wide(const std::string& s)
        {
            const int n = MultiByteToWideChar(CP_UTF8, 0, s.data(), static_cast<int>(s.size()), nullptr, 0);
            std::wstring w(static_cast<std::size_t>(std::max(0, n)), L'\0');
            MultiByteToWideChar(CP_UTF8, 0, s.data(), static_cast<int>(s.size()), &w[0], n);
            return w;
        }
        std::string module_dir()  // ends with a slash
        {
            HMODULE m = nullptr;
            GetModuleHandleExW(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS | GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT,
                               reinterpret_cast<LPCWSTR>(&module_dir), &m);
            std::wstring w(32768, L'\0');
            w.resize(GetModuleFileNameW(m, &w[0], static_cast<DWORD>(w.size())));
            const std::size_t i = w.find_last_of(L"\\/");
            return i == std::wstring::npos ? std::string() : utf8(w.substr(0, i + 1));
        }
        void* open_library(const std::string& path, std::string& why)
        {
            HMODULE m = LoadLibraryExW(wide(path).c_str(), nullptr, LOAD_WITH_ALTERED_SEARCH_PATH);
            if (!m) why = "Windows error " + std::to_string(GetLastError());
            return m;
        }
        void* symbol(void* lib, const char* name)
        {
            return reinterpret_cast<void*>(GetProcAddress(static_cast<HMODULE>(lib), name));
        }
#else
#if defined(__APPLE__)
        [[maybe_unused]] constexpr const char* kLibrary = "libmediapipe.dylib";  // unused on Intel Macs
#else
        constexpr const char* kLibrary = "libmediapipe.so";
#endif
        std::string module_dir()
        {
            Dl_info info{};
            if (!dladdr(reinterpret_cast<void*>(&module_dir), &info) || !info.dli_fname) return {};
            const std::string p = info.dli_fname;
            const std::size_t i = p.rfind('/');
            return i == std::string::npos ? std::string("./") : p.substr(0, i + 1);
        }
        [[maybe_unused]] void* open_library(const std::string& path, std::string& why)
        {
            void* h = dlopen(path.c_str(), RTLD_NOW | RTLD_LOCAL);
            if (!h)
                if (const char* e = dlerror()) why = e;
            return h;
        }
        [[maybe_unused]] void* symbol(void* lib, const char* name) { return dlsym(lib, name); }
#endif

        Error open_mediapipe()
        {
#if defined(__APPLE__) && !defined(__aarch64__)
            return { NotSupported, "MediaPipe for macOS needs an Apple silicon Mac" };
#else
            std::string why;
            void* lib = nullptr;
            const std::string dir = module_dir();
            // beside this library; macOS apps: in the neighbour folders too
            for (const char* sub : { "", "../Frameworks/", "../Resources/" })
            {
                std::string w;
                lib = open_library(dir + sub + kLibrary, w);
                if (lib) break;
                if (why.empty()) why = w;
            }
            if (!lib) return { LibraryMissing, std::string(kLibrary) + " could not be opened from " + dir + " (" + why + ")" };
            const char* missing = nullptr;
#define X(name)                                                              \
    g_api.name = reinterpret_cast<decltype(g_api.name)>(symbol(lib, #name)); \
    if (!g_api.name) missing = #name;
            MPX_FUNCTIONS(X)
#undef X
            if (missing) return { LibraryMissing, std::string(kLibrary) + " is not MediaPipe 0.10.33 (no " + missing + ")" };
            return {};
#endif
        }

        Error ensure()
        {
            static std::once_flag once;
            std::call_once(once, [] { g_state = open_mediapipe(); });
            return g_state;
        }

        // MediaPipe's own message, freed
        Error failed(std::int32_t status, MpStatus s, char* message, const char* what)
        {
            std::string m = message ? message : (std::string(what) + " failed with MediaPipe status " + std::to_string(static_cast<int>(s)));
            if (message) g_api.MpErrorFree(message);
            return { status, m };
        }

        struct ImageHolder
        {
            MpImagePtr p = nullptr;
            ImageHolder() = default;
            ImageHolder(const ImageHolder&) = delete;
            ImageHolder& operator=(const ImageHolder&) = delete;
            ~ImageHolder() { if (p) g_api.MpImageFree(p); }
        };

        std::vector<Category> copy_categories(const ::Category* c, std::uint32_t n)
        {
            std::vector<Category> out(n);
            for (std::uint32_t i = 0; i < n; ++i)
            {
                out[i].index = c[i].index;
                out[i].score = c[i].score;
                if (c[i].category_name) out[i].name = c[i].category_name;
            }
            return out;
        }

        // NormalizedLandmarks and Landmarks have the same fields
        template <typename T>
        std::vector<float> copy_landmarks(const T& l)
        {
            std::vector<float> out;
            out.reserve(l.landmarks_count * kLandmarkFloats);
            for (std::uint32_t i = 0; i < l.landmarks_count; ++i)
            {
                const auto& p = l.landmarks[i];
                out.push_back(p.x);
                out.push_back(p.y);
                out.push_back(p.z);
                out.push_back(p.has_visibility ? p.visibility : 1.0f);
                out.push_back(p.has_presence ? p.presence : 1.0f);
            }
            return out;
        }

        // A bug in MediaPipe 0.10.33: MpImageDataFloat32 aborts the whole process when the rows of a float image are
        // padded, which happens when the width is not a multiple of 4. The core gives tasks with masks pictures whose sides
        // are multiples of 4 (to_multiple_of_4); should a padded mask come anyway, it is read pixel by pixel (slow, but safe).
        Error copy_float_mask(MpImagePtr m, Result& out)
        {
            const int w = g_api.MpImageGetWidth(m), h = g_api.MpImageGetHeight(m);
            std::vector<float> v(static_cast<std::size_t>(w) * static_cast<std::size_t>(h));
            char* msg = nullptr;
            MpStatus s = kMpOk;
            if (g_api.MpImageIsContiguous(m))
            {
                const float* data = nullptr;
                s = g_api.MpImageDataFloat32(m, &data, &msg);
                if (s == kMpOk && data) std::memcpy(v.data(), data, v.size() * sizeof(float));
            }
            else
            {
                std::size_t i = 0;
                for (int y = 0; y < h && s == kMpOk; ++y)
                    for (int x = 0; x < w && s == kMpOk; ++x)
                    {
                        int pos[2] = { y, x };
                        s = g_api.MpImageGetValueFloat32(m, pos, 2, &v[i++], &msg);
                    }
            }
            if (s != kMpOk) return failed(InferenceFailed, s, msg, "reading a mask");
            out.mask_width = w;
            out.mask_height = h;
            out.masks.push_back(std::move(v));
            return {};
        }

        std::vector<const char*> pointers(const std::vector<std::string>& v)
        {
            std::vector<const char*> out;
            for (const std::string& s : v) out.push_back(s.c_str());
            return out;
        }

        class CapiEngine final : public Engine
        {
        public:
            ~CapiEngine() override
            {
                char* msg = nullptr;
                switch (handle_ ? type_ : -1)
                {
                case HandLandmarker: g_api.MpHandLandmarkerClose(static_cast<MpHandLandmarkerPtr>(handle_), &msg); break;
                case GestureRecognizer: g_api.MpGestureRecognizerClose(static_cast<MpGestureRecognizerPtr>(handle_), &msg); break;
                case PoseLandmarker: g_api.MpPoseLandmarkerClose(static_cast<MpPoseLandmarkerPtr>(handle_), &msg); break;
                case FaceLandmarker: g_api.MpFaceLandmarkerClose(static_cast<MpFaceLandmarkerPtr>(handle_), &msg); break;
                case FaceDetector: g_api.MpFaceDetectorClose(static_cast<MpFaceDetectorPtr>(handle_), &msg); break;
                case ObjectDetector: g_api.MpObjectDetectorClose(static_cast<MpObjectDetectorPtr>(handle_), &msg); break;
                case ImageSegmenter: g_api.MpImageSegmenterClose(static_cast<MpImageSegmenterPtr>(handle_), &msg); break;
                default: break;
                }
                if (msg) g_api.MpErrorFree(msg);
            }

            Error create(std::int32_t type, const ModelBytes& model, const Options& o) override
            {
                if (Error e = ensure()) return e;
                type_ = type;
                model_ = model;  // MediaPipe may read it as long as the task lives
                max_results_ = static_cast<std::size_t>(o.max_results);
                live_ = o.mode == ModeLive;
                const ::RunningMode mode = live_ ? ::VIDEO : ::IMAGE;
                ::BaseOptions base{};
                base.model_asset_buffer = reinterpret_cast<const char*>(model->data());
                base.model_asset_buffer_count = static_cast<unsigned int>(model->size());
                base.delegate = ::CPU;  // the official desktop builds have no GPU code
                std::vector<const char*> allow = pointers(o.allow), deny = pointers(o.deny);

                char* msg = nullptr;
                MpStatus s = kMpUnknown;
                switch (type)
                {
                case HandLandmarker:
                {
                    ::HandLandmarkerOptions x{};
                    x.base_options = base;
                    x.running_mode = mode;
                    x.num_hands = o.max_results;
                    x.min_hand_detection_confidence = o.min_detection;
                    x.min_hand_presence_confidence = o.min_presence;
                    x.min_tracking_confidence = o.min_tracking;
                    s = make(g_api.MpHandLandmarkerCreate, x, &msg);
                    break;
                }
                case GestureRecognizer:
                {
                    ::GestureRecognizerOptions x{};
                    x.base_options = base;
                    x.running_mode = mode;
                    x.num_hands = o.max_results;
                    x.min_hand_detection_confidence = o.min_detection;
                    x.min_hand_presence_confidence = o.min_presence;
                    x.min_tracking_confidence = o.min_tracking;
                    ::ClassifierOptions& canned = x.canned_gestures_classifier_options;
                    canned.display_names_locale = "";
                    canned.max_results = -1;
                    canned.category_allowlist = allow.empty() ? nullptr : allow.data();
                    canned.category_allowlist_count = static_cast<std::uint32_t>(allow.size());
                    canned.category_denylist = deny.empty() ? nullptr : deny.data();
                    canned.category_denylist_count = static_cast<std::uint32_t>(deny.size());
                    x.custom_gestures_classifier_options.display_names_locale = "";
                    x.custom_gestures_classifier_options.max_results = -1;
                    s = make(g_api.MpGestureRecognizerCreate, x, &msg);
                    break;
                }
                case PoseLandmarker:
                {
                    ::PoseLandmarkerOptions x{};
                    x.base_options = base;
                    x.running_mode = mode;
                    x.num_poses = o.max_results;
                    x.min_pose_detection_confidence = o.min_detection;
                    x.min_pose_presence_confidence = o.min_presence;
                    x.min_tracking_confidence = o.min_tracking;
                    x.output_segmentation_masks = o.pose_masks;
                    s = make(g_api.MpPoseLandmarkerCreate, x, &msg);
                    break;
                }
                case FaceLandmarker:
                {
                    ::FaceLandmarkerOptions x{};
                    x.base_options = base;
                    x.running_mode = mode;
                    x.num_faces = o.max_results;
                    x.min_face_detection_confidence = o.min_detection;
                    x.min_face_presence_confidence = o.min_presence;
                    x.min_tracking_confidence = o.min_tracking;
                    x.output_face_blendshapes = o.blendshapes;
                    x.output_facial_transformation_matrixes = o.transforms;
                    s = make(g_api.MpFaceLandmarkerCreate, x, &msg);
                    break;
                }
                case FaceDetector:
                {
                    ::FaceDetectorOptions x{};
                    x.base_options = base;
                    x.running_mode = mode;
                    x.min_detection_confidence = o.min_detection;
                    x.min_suppression_threshold = o.min_suppression;
                    s = make(g_api.MpFaceDetectorCreate, x, &msg);
                    break;
                }
                case ObjectDetector:
                {
                    ::ObjectDetectorOptions x{};
                    x.base_options = base;
                    x.running_mode = mode;
                    x.display_names_locale = "";
                    x.max_results = o.max_results;
                    x.score_threshold = o.min_detection;
                    x.category_allowlist = allow.empty() ? nullptr : allow.data();
                    x.category_allowlist_count = static_cast<std::uint32_t>(allow.size());
                    x.category_denylist = deny.empty() ? nullptr : deny.data();
                    x.category_denylist_count = static_cast<std::uint32_t>(deny.size());
                    s = make(g_api.MpObjectDetectorCreate, x, &msg);
                    break;
                }
                case ImageSegmenter:
                {
                    ::ImageSegmenterOptions x{};
                    x.base_options = base;
                    x.running_mode = mode;
                    x.display_names_locale = "";  // MediaPipe reads it without checking for null
                    x.output_confidence_masks = true;  // the core makes the category mask
                    x.output_category_mask = false;
                    s = make(g_api.MpImageSegmenterCreate, x, &msg);
                    break;
                }
                default: return { InvalidArgument, "unknown task type" };
                }
                if (s != kMpOk || !handle_)
                {
                    handle_ = nullptr;
                    return failed(ModelInvalid, s, msg, "loading the model");
                }
                return {};
            }

            std::vector<std::string> labels() override
            {
                std::vector<std::string> out;
                if (type_ != ImageSegmenter || !handle_) return out;
                MpStringList l{};
                char* msg = nullptr;
                if (g_api.MpImageSegmenterGetLabels(static_cast<MpImageSegmenterPtr>(handle_), &l, &msg) == kMpOk)
                {
                    for (int i = 0; i < l.num_strings; ++i) out.push_back(l.strings[i] ? l.strings[i] : "");
                    g_api.MpStringListFree(&l);
                }
                if (msg) g_api.MpErrorFree(msg);
                return out;
            }

            Error run(const Image& image, std::int64_t time, Result& out) override
            {
                ImageHolder img;
                char* msg = nullptr;
                const MpStatus si = g_api.MpImageCreateFromUint8Data(image.channels == 4 ? kMpImageFormatSrgba : kMpImageFormatSrgb, image.width,
                                                                     image.height, image.pixels.data(), static_cast<int>(image.pixels.size()),
                                                                     &img.p, &msg);
                if (si != kMpOk || !img.p) return failed(InferenceFailed, si, msg, "reading the picture");

// Runs the task and frees MediaPipe's result at the end of the block
#define MPX_RUN(Task, Verb, ResultType)                                                                 \
    ::ResultType r{};                                                                                   \
    const auto h = static_cast<Mp##Task##Ptr>(handle_);                                                 \
    const MpStatus s = live_ ? g_api.Mp##Task##Verb##ForVideo(h, img.p, nullptr, time, &r, &msg)             \
                             : g_api.Mp##Task##Verb##Image(h, img.p, nullptr, &r, &msg);                     \
    if (s != kMpOk) return failed(InferenceFailed, s, msg, "the analysis");                             \
    const std::unique_ptr<::ResultType, decltype(g_api.Mp##Task##CloseResult)> closer(&r, g_api.Mp##Task##CloseResult);

                switch (type_)
                {
                case HandLandmarker:
                {
                    MPX_RUN(HandLandmarker, Detect, HandLandmarkerResult)
                    copy_hands(r, out);
                    return {};
                }
                case GestureRecognizer:
                {
                    MPX_RUN(GestureRecognizer, Recognize, GestureRecognizerResult)
                    copy_hands(r, out);
                    for (std::uint32_t i = 0; i < r.gestures_count && i < out.items.size(); ++i)
                        out.items[i].gestures = copy_categories(r.gestures[i].categories, r.gestures[i].categories_count);
                    return {};
                }
                case PoseLandmarker:
                {
                    MPX_RUN(PoseLandmarker, Detect, PoseLandmarkerResult)
                    out.items.resize(r.pose_landmarks_count);
                    for (std::uint32_t i = 0; i < r.pose_landmarks_count; ++i)
                    {
                        out.items[i].landmarks = copy_landmarks(r.pose_landmarks[i]);
                        if (i < r.pose_world_landmarks_count) out.items[i].world = copy_landmarks(r.pose_world_landmarks[i]);
                    }
                    for (std::uint32_t i = 0; i < r.segmentation_masks_count; ++i)
                        if (Error e = copy_float_mask(r.segmentation_masks[i], out)) return e;
                    return {};
                }
                case FaceLandmarker:
                {
                    MPX_RUN(FaceLandmarker, Detect, FaceLandmarkerResult)
                    out.items.resize(r.face_landmarks_count);
                    for (std::uint32_t i = 0; i < r.face_landmarks_count; ++i)
                    {
                        Item& it = out.items[i];
                        it.landmarks = copy_landmarks(r.face_landmarks[i]);
                        if (i < r.face_blendshapes_count)
                        {
                            it.blendshapes = copy_categories(r.face_blendshapes[i].categories, r.face_blendshapes[i].categories_count);
                            std::sort(it.blendshapes.begin(), it.blendshapes.end(), [](const Category& a, const Category& b) { return a.index < b.index; });
                        }
                        if (i < r.facial_transformation_matrixes_count)
                        {
                            const ::Matrix& m = r.facial_transformation_matrixes[i];
                            if (m.data && m.rows == 4 && m.cols == 4) it.transform.assign(m.data, m.data + 16);  // column by column
                        }
                    }
                    return {};
                }
                case FaceDetector:
                {
                    MPX_RUN(FaceDetector, Detect, FaceDetectorResult)
                    copy_detections(r, image, out);
                    if (out.items.size() > max_results_) out.items.resize(max_results_);  // MediaPipe has no limit here
                    return {};
                }
                case ObjectDetector:
                {
                    MPX_RUN(ObjectDetector, Detect, ObjectDetectorResult)
                    copy_detections(r, image, out);
                    return {};
                }
                case ImageSegmenter:
                {
                    MPX_RUN(ImageSegmenter, Segment, ImageSegmenterResult)
                    for (std::uint32_t i = 0; i < r.confidence_masks_count; ++i)
                        if (Error e = copy_float_mask(r.confidence_masks[i], out)) return e;
                    return {};
                }
                default: return { InvalidArgument, "unknown task type" };
                }
#undef MPX_RUN
            }

        private:
            // MpXxxCreate(options, &task, &message) for every task type
            template <typename Create, typename Opts>
            MpStatus make(Create create, Opts& options, char** msg)
            {
                return make_typed(create, options, msg);
            }
            template <typename Ptr, typename O, typename Opts>
            MpStatus make_typed(MpStatus (*create)(O*, Ptr*, char**), Opts& options, char** msg)
            {
                Ptr task = nullptr;
                const MpStatus s = create(&options, &task, msg);
                handle_ = task;
                return s;
            }

            template <typename R>
            static void copy_hands(const R& r, Result& out)
            {
                out.items.resize(r.hand_landmarks_count);
                for (std::uint32_t i = 0; i < r.hand_landmarks_count; ++i)
                {
                    Item& it = out.items[i];
                    it.landmarks = copy_landmarks(r.hand_landmarks[i]);
                    if (i < r.hand_world_landmarks_count) it.world = copy_landmarks(r.hand_world_landmarks[i]);
                    if (i < r.handedness_count) it.handedness = copy_categories(r.handedness[i].categories, r.handedness[i].categories_count);
                }
            }

            static void copy_detections(const ::DetectionResult& r, const Image& image, Result& out)
            {
                const float w = static_cast<float>(image.width), h = static_cast<float>(image.height);
                out.items.resize(r.detections_count);
                for (std::uint32_t i = 0; i < r.detections_count; ++i)
                {
                    const ::Detection& d = r.detections[i];
                    Item& it = out.items[i];
                    it.objects = copy_categories(d.categories, d.categories_count);
                    const ::MPRect& b = d.bounding_box;
                    it.box = { static_cast<float>(b.left) / w, static_cast<float>(b.top) / h, static_cast<float>(b.right - b.left) / w,
                               static_cast<float>(b.bottom - b.top) / h, it.objects.empty() ? 0.0f : it.objects[0].score };
                    for (std::uint32_t k = 0; k < d.keypoints_count; ++k)
                    {
                        it.keypoints.push_back(d.keypoints[k].x);
                        it.keypoints.push_back(d.keypoints[k].y);
                    }
                }
            }

            std::int32_t type_ = -1;
            bool live_ = false;
            std::size_t max_results_ = 1;
            void* handle_ = nullptr;
            ModelBytes model_;
        };
    }  // namespace

    namespace platform
    {
        Error availability() { return ensure(); }

        std::string library_version() { return ensure() ? std::string() : std::string("0.10.33"); }

        std::unique_ptr<Engine> make_engine() { return std::make_unique<CapiEngine>(); }

        int image_channels() { return 3; }

        bool read_file(const std::string& path, std::vector<std::uint8_t>& out)
        {
            // Included files are beside the game; Igor makes their names lower-case on macOS and Linux
            std::string low = path;
            for (char& c : low)
                if (c >= 'A' && c <= 'Z') c = static_cast<char>(c + 32);
            const std::string dir = module_dir();
            for (const char* sub : { "", "../Resources/", "assets/", "../" })
                for (const std::string& p : { path, low })
                    if (read_whole_file(dir + sub + p, out)) return true;
#if defined(__linux__)
            // A full path (working_directory + "My.task"): the folders above the game keep their case, so the names are
            // made lower-case one by one, from the file upwards
            if (!path.empty() && path[0] == '/')
                for (std::size_t i = path.rfind('/'); i != 0 && i != std::string::npos; i = path.rfind('/', i - 1))
                    if (read_whole_file(path.substr(0, i) + low.substr(i), out)) return true;
#endif
            return false;
        }
    }  // namespace platform
}  // namespace mpx
