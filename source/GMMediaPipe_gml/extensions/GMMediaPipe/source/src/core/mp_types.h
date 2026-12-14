#pragma once
// GMMediaPipe core: the types shared by the task manager (mp_core) and the engines (one per platform).
// Nothing here knows about GameMaker or about a particular MediaPipe library.
#include <cstddef>
#include <cstdint>
#include <memory>
#include <string>
#include <vector>

namespace mpx
{
    // The values of the GML enums (spec.gmidl)
    enum Status : std::int32_t
    {
        Ok = 0, NotSupported = -1, LibraryMissing = -2, InvalidHandle = -3, InvalidArgument = -4, ModelNotFound = -5,
        ModelInvalid = -6, NotReady = -7, WrongMode = -8, BufferTooSmall = -9, OutOfRange = -10, NoData = -11,
        InferenceFailed = -12, Cancelled = -13, TooMany = -14, CameraNotFound = -15
    };
    enum TaskType : std::int32_t
    {
        HandLandmarker = 0, GestureRecognizer, PoseLandmarker, FaceLandmarker, FaceDetector, ObjectDetector,
        ImageSegmenter, TaskTypeCount
    };
    enum Mode : std::int32_t { ModeImage = 0, ModeLive = 1 };
    enum Delegate : std::int32_t { DelegateCpu = 0, DelegateGpu = 1 };
    enum Format : std::int32_t { Rgba8 = 0, Bgra8, Rgb8, Gray8, Nv12, Nv21, I420, Yuy2, FormatCount };
    enum Data : std::int32_t { Landmarks = 0, WorldLandmarks, Blendshapes, Transform, Box, Keypoints, DataCount };
    enum CategoryKind : std::int32_t { Handedness = 0, Gesture, Object, Blendshape, CategoryKindCount };
    enum MaskFormat : std::int32_t { MaskRgba8 = 0, MaskGray8, MaskFloat32, MaskFormatCount };

    constexpr std::size_t kLandmarkFloats = 5;  // x, y, z, visibility, presence

    struct Error
    {
        std::int32_t status = Ok;
        std::string message;
        explicit operator bool() const { return status != Ok; }
    };

    struct Options
    {
        std::int32_t mode = ModeImage;
        std::int32_t delegate = DelegateCpu;
        std::int32_t max_results = 1;
        float min_detection = 0.5f;
        float min_presence = 0.5f;
        float min_tracking = 0.5f;
        float min_suppression = 0.5f;
        bool blendshapes = false;
        bool transforms = false;
        bool pose_masks = false;
        bool confidence_masks = true;
        bool category_mask = false;
        std::vector<std::string> allow;
        std::vector<std::string> deny;
    };

    // A model: its bytes. Engines get the whole file in memory, so a game can keep models anywhere (or encrypted).
    using ModelBytes = std::shared_ptr<const std::vector<std::uint8_t>>;

    // A picture without row padding, 3 (RGB) or 4 (RGBA) bytes per pixel: what the engine asked for
    struct Image
    {
        int width = 0;
        int height = 0;
        int channels = 0;
        std::vector<std::uint8_t> pixels;
    };

    struct Category
    {
        std::int32_t index = -1;
        float score = 0.0f;
        std::string name;
    };

    // One hand / body / face / object
    struct Item
    {
        std::vector<float> landmarks;  // kLandmarkFloats per landmark
        std::vector<float> world;      // the same, in metres
        std::vector<Category> handedness;
        std::vector<Category> gestures;
        std::vector<Category> objects;
        std::vector<Category> blendshapes;
        std::vector<float> transform;  // 16 floats (translation in 12-14), or empty
        std::vector<float> box;        // left, top, width, height (0..1), score, or empty
        std::vector<float> keypoints;  // x, y per keypoint
    };

    struct Result
    {
        std::vector<Item> items;
        int mask_width = 0;
        int mask_height = 0;
        std::vector<std::vector<float>> masks;    // 0..1, mask_width * mask_height each
        std::vector<std::uint8_t> category_mask;  // class numbers, or empty
        // filled by the core
        std::int32_t handle = 0;
        std::int32_t task = 0;
        std::int32_t task_type = 0;
        int image_width = 0;
        int image_height = 0;
        int rotation = 0;
        bool mirrored = false;
        double timestamp = 0.0;
        double inference_ms = 0.0;
    };

    // One loaded MediaPipe task. The core calls create once, then run from one thread at a time.
    class Engine
    {
    public:
        virtual ~Engine() = default;
        // ImageSegmenter: always answer all confidence masks ; the core does the rest
        virtual Error create(std::int32_t type, const ModelBytes& model, const Options& options) = 0;
        // The picture is upright: the core has turned it already. timestamp_ms always goes up (Live mode only).
        virtual Error run(const Image& image, std::int64_t timestamp_ms, Result& out) = 0;
        virtual std::vector<std::string> labels() { return {}; }
    };

    // Implemented by the platform (engine_capi.cpp, engine_android.cpp, engine_ios.mm)
    namespace platform
    {
        Error availability();           // Ok, NotSupported or LibraryMissing
        std::string library_version();  // "" when not available
        std::unique_ptr<Engine> make_engine();
        int image_channels();           // 3 (RGB) or 4 (RGBA): the pixels run() gets
        // Reads an included file that a plain open does not find (beside the game, Android assets...)
        bool read_file(const std::string& path, std::vector<std::uint8_t>& out);
    }  // namespace platform

    bool read_whole_file(const std::string& path, std::vector<std::uint8_t>& out);  // UTF-8 path
}  // namespace mpx
