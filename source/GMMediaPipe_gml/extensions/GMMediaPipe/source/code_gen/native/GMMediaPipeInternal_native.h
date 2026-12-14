// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include <cstdint>
#include <string_view>
#include <vector>
#include <array>
#include <optional>
#include "core/GMExtWire.h"

namespace gm_consts
{
}


namespace gm_enums
{
    enum class MediaPipeStatus : std::int32_t
    {
        Ok = 0,
        NotSupported = -1,
        LibraryMissing = -2,
        InvalidHandle = -3,
        InvalidArgument = -4,
        ModelNotFound = -5,
        ModelInvalid = -6,
        NotReady = -7,
        WrongMode = -8,
        BufferTooSmall = -9,
        OutOfRange = -10,
        NoData = -11,
        InferenceFailed = -12,
        Cancelled = -13,
        TooMany = -14,
        CameraNotFound = -15
    };

    enum class MediaPipeTask : std::int32_t
    {
        HandLandmarker = 0,
        GestureRecognizer = 1,
        PoseLandmarker = 2,
        FaceLandmarker = 3,
        FaceDetector = 4,
        ObjectDetector = 5,
        ImageSegmenter = 6
    };

    enum class MediaPipeMode : std::int32_t
    {
        Image = 0,
        Live = 1
    };

    enum class MediaPipeDelegate : std::int32_t
    {
        Cpu = 0,
        Gpu = 1
    };

    enum class MediaPipeFormat : std::int32_t
    {
        Rgba8 = 0,
        Bgra8 = 1,
        Rgb8 = 2,
        Gray8 = 3,
        Nv12 = 4,
        Nv21 = 5,
        I420 = 6,
        Yuy2 = 7
    };

    enum class MediaPipeData : std::int32_t
    {
        Landmarks = 0,
        WorldLandmarks = 1,
        Blendshapes = 2,
        Transform = 3,
        Box = 4,
        Keypoints = 5
    };

    enum class MediaPipeCategoryKind : std::int32_t
    {
        Handedness = 0,
        Gesture = 1,
        Object = 2,
        Blendshape = 3
    };

    enum class MediaPipeMaskFormat : std::int32_t
    {
        Rgba8 = 0,
        Gray8 = 1,
        Float32 = 2
    };

}


namespace gm_structs
{
    struct MediaPipeOptions;
    struct MediaPipeTaskInfo;
    struct MediaPipeResultInfo;
    struct MediaPipeCategory;
    struct MediaPipeStats;

    struct MediaPipeOptions
    {
        std::optional<double> mode;
        std::optional<double> delegate;
        std::optional<double> max_results;
        std::optional<double> min_detection_confidence;
        std::optional<double> min_presence_confidence;
        std::optional<double> min_tracking_confidence;
        std::optional<double> min_suppression_threshold;
        std::optional<bool> blendshapes;
        std::optional<bool> transforms;
        std::optional<bool> pose_masks;
        std::optional<bool> confidence_masks;
        std::optional<bool> category_mask;
        std::optional<std::string> allow;
        std::optional<std::string> deny;
    };

    struct MediaPipeTaskInfo
    {
        std::int32_t task;
        std::int32_t task_type;
        bool success;
        std::int32_t status;
        std::string error_message;
        double load_ms;
    };

    struct MediaPipeResultInfo
    {
        std::int32_t task;
        std::int32_t result;
        std::int32_t task_type;
        bool success;
        std::int32_t status;
        std::string error_message;
        std::int32_t item_count;
        std::int32_t landmark_count;
        std::int32_t mask_count;
        bool has_category_mask;
        std::int32_t mask_width;
        std::int32_t mask_height;
        std::int32_t image_width;
        std::int32_t image_height;
        std::int32_t rotation;
        bool mirrored;
        double timestamp;
        double inference_ms;
    };

    struct MediaPipeCategory
    {
        bool found;
        std::int32_t category_index;
        double score;
        std::string category_name;
    };

    struct MediaPipeStats
    {
        std::int32_t submitted;
        std::int32_t processed;
        std::int32_t dropped;
        std::int32_t failed;
        bool working;
        double last_ms;
        double average_ms;
    };

}

namespace gm::wire::codec
{
    template<>
    inline void writeValue<gm_structs::MediaPipeOptions>(gm::byteio::IByteWriter& _buf, const gm_structs::MediaPipeOptions& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.mode);
        gm::wire::codec::writeValue(_buf, obj.delegate);
        gm::wire::codec::writeValue(_buf, obj.max_results);
        gm::wire::codec::writeValue(_buf, obj.min_detection_confidence);
        gm::wire::codec::writeValue(_buf, obj.min_presence_confidence);
        gm::wire::codec::writeValue(_buf, obj.min_tracking_confidence);
        gm::wire::codec::writeValue(_buf, obj.min_suppression_threshold);
        gm::wire::codec::writeValue(_buf, obj.blendshapes);
        gm::wire::codec::writeValue(_buf, obj.transforms);
        gm::wire::codec::writeValue(_buf, obj.pose_masks);
        gm::wire::codec::writeValue(_buf, obj.confidence_masks);
        gm::wire::codec::writeValue(_buf, obj.category_mask);
        gm::wire::codec::writeValue(_buf, obj.allow);
        gm::wire::codec::writeValue(_buf, obj.deny);
    }

    template<>
    inline gm_structs::MediaPipeOptions readValue<gm_structs::MediaPipeOptions>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::MediaPipeOptions obj;
        obj.mode = gm::wire::codec::readOptional<double>(_buf);
        obj.delegate = gm::wire::codec::readOptional<double>(_buf);
        obj.max_results = gm::wire::codec::readOptional<double>(_buf);
        obj.min_detection_confidence = gm::wire::codec::readOptional<double>(_buf);
        obj.min_presence_confidence = gm::wire::codec::readOptional<double>(_buf);
        obj.min_tracking_confidence = gm::wire::codec::readOptional<double>(_buf);
        obj.min_suppression_threshold = gm::wire::codec::readOptional<double>(_buf);
        obj.blendshapes = gm::wire::codec::readOptional<bool>(_buf);
        obj.transforms = gm::wire::codec::readOptional<bool>(_buf);
        obj.pose_masks = gm::wire::codec::readOptional<bool>(_buf);
        obj.confidence_masks = gm::wire::codec::readOptional<bool>(_buf);
        obj.category_mask = gm::wire::codec::readOptional<bool>(_buf);
        obj.allow = gm::wire::codec::readOptional<std::string>(_buf);
        obj.deny = gm::wire::codec::readOptional<std::string>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::MediaPipeTaskInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::MediaPipeTaskInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.task);
        gm::wire::codec::writeValue(_buf, obj.task_type);
        gm::wire::codec::writeValue(_buf, obj.success);
        gm::wire::codec::writeValue(_buf, obj.status);
        gm::wire::codec::writeValue(_buf, obj.error_message);
        gm::wire::codec::writeValue(_buf, obj.load_ms);
    }

    template<>
    inline gm_structs::MediaPipeTaskInfo readValue<gm_structs::MediaPipeTaskInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::MediaPipeTaskInfo obj;
        obj.task = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.task_type = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.success = gm::wire::codec::readValue<bool>(_buf);
        obj.status = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.error_message = gm::wire::codec::readValue<std::string>(_buf);
        obj.load_ms = gm::wire::codec::readValue<double>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::MediaPipeResultInfo>(gm::byteio::IByteWriter& _buf, const gm_structs::MediaPipeResultInfo& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.task);
        gm::wire::codec::writeValue(_buf, obj.result);
        gm::wire::codec::writeValue(_buf, obj.task_type);
        gm::wire::codec::writeValue(_buf, obj.success);
        gm::wire::codec::writeValue(_buf, obj.status);
        gm::wire::codec::writeValue(_buf, obj.error_message);
        gm::wire::codec::writeValue(_buf, obj.item_count);
        gm::wire::codec::writeValue(_buf, obj.landmark_count);
        gm::wire::codec::writeValue(_buf, obj.mask_count);
        gm::wire::codec::writeValue(_buf, obj.has_category_mask);
        gm::wire::codec::writeValue(_buf, obj.mask_width);
        gm::wire::codec::writeValue(_buf, obj.mask_height);
        gm::wire::codec::writeValue(_buf, obj.image_width);
        gm::wire::codec::writeValue(_buf, obj.image_height);
        gm::wire::codec::writeValue(_buf, obj.rotation);
        gm::wire::codec::writeValue(_buf, obj.mirrored);
        gm::wire::codec::writeValue(_buf, obj.timestamp);
        gm::wire::codec::writeValue(_buf, obj.inference_ms);
    }

    template<>
    inline gm_structs::MediaPipeResultInfo readValue<gm_structs::MediaPipeResultInfo>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::MediaPipeResultInfo obj;
        obj.task = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.result = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.task_type = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.success = gm::wire::codec::readValue<bool>(_buf);
        obj.status = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.error_message = gm::wire::codec::readValue<std::string>(_buf);
        obj.item_count = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.landmark_count = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.mask_count = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.has_category_mask = gm::wire::codec::readValue<bool>(_buf);
        obj.mask_width = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.mask_height = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.image_width = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.image_height = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.rotation = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.mirrored = gm::wire::codec::readValue<bool>(_buf);
        obj.timestamp = gm::wire::codec::readValue<double>(_buf);
        obj.inference_ms = gm::wire::codec::readValue<double>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::MediaPipeCategory>(gm::byteio::IByteWriter& _buf, const gm_structs::MediaPipeCategory& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.found);
        gm::wire::codec::writeValue(_buf, obj.category_index);
        gm::wire::codec::writeValue(_buf, obj.score);
        gm::wire::codec::writeValue(_buf, obj.category_name);
    }

    template<>
    inline gm_structs::MediaPipeCategory readValue<gm_structs::MediaPipeCategory>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::MediaPipeCategory obj;
        obj.found = gm::wire::codec::readValue<bool>(_buf);
        obj.category_index = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.score = gm::wire::codec::readValue<double>(_buf);
        obj.category_name = gm::wire::codec::readValue<std::string>(_buf);
        return obj;
    }

    template<>
    inline void writeValue<gm_structs::MediaPipeStats>(gm::byteio::IByteWriter& _buf, const gm_structs::MediaPipeStats& obj)
    {
        gm::wire::codec::writeValue(_buf, obj.submitted);
        gm::wire::codec::writeValue(_buf, obj.processed);
        gm::wire::codec::writeValue(_buf, obj.dropped);
        gm::wire::codec::writeValue(_buf, obj.failed);
        gm::wire::codec::writeValue(_buf, obj.working);
        gm::wire::codec::writeValue(_buf, obj.last_ms);
        gm::wire::codec::writeValue(_buf, obj.average_ms);
    }

    template<>
    inline gm_structs::MediaPipeStats readValue<gm_structs::MediaPipeStats>(gm::byteio::BufferReader& _buf)
    {
        gm_structs::MediaPipeStats obj;
        obj.submitted = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.processed = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.dropped = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.failed = gm::wire::codec::readValue<std::int32_t>(_buf);
        obj.working = gm::wire::codec::readValue<bool>(_buf);
        obj.last_ms = gm::wire::codec::readValue<double>(_buf);
        obj.average_ms = gm::wire::codec::readValue<double>(_buf);
        return obj;
    }

}

namespace gm::wire::details
{
    template<>
    struct gm_struct_traits<gm_structs::MediaPipeOptions>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 0;
    };

    template<>
    struct gm_struct_traits<gm_structs::MediaPipeTaskInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 1;
    };

    template<>
    struct gm_struct_traits<gm_structs::MediaPipeResultInfo>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 2;
    };

    template<>
    struct gm_struct_traits<gm_structs::MediaPipeCategory>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 3;
    };

    template<>
    struct gm_struct_traits<gm_structs::MediaPipeStats>
    {
        static constexpr bool is_gm_struct = true;
        static constexpr std::uint32_t codec_id = 4;
    };

}

std::string mediapipe_get_version();
std::string mediapipe_get_library_version();
std::int32_t mediapipe_get_availability();
std::string mediapipe_last_error();
std::int32_t mediapipe_task_create(std::int32_t task_type, std::string_view model_path, const std::optional<gm_structs::MediaPipeOptions>& options, const gm::wire::GMFunction& callback);
std::int32_t mediapipe_task_create_from_buffer(std::int32_t task_type, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t size, const std::optional<gm_structs::MediaPipeOptions>& options, const gm::wire::GMFunction& callback);
std::int32_t mediapipe_task_set_listener(std::int32_t task, const gm::wire::GMFunction& listener);
std::int32_t mediapipe_task_clear_listener(std::int32_t task);
std::int32_t mediapipe_task_destroy(std::int32_t task);
std::int32_t mediapipe_destroy_all();
bool mediapipe_task_is_valid(std::int32_t task);
bool mediapipe_task_is_ready(std::int32_t task);
gm_structs::MediaPipeStats mediapipe_task_get_stats(std::int32_t task);
std::int32_t mediapipe_task_label_count(std::int32_t task);
std::string mediapipe_task_get_label(std::int32_t task, std::int32_t index);
std::int32_t mediapipe_detect_buffer(std::int32_t task, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t width, std::int32_t height, std::int32_t stride, std::int32_t format, std::int32_t rotation);
std::int32_t mediapipe_submit_buffer(std::int32_t task, gm::wire::GMBuffer buffer, std::int32_t offset, std::int32_t width, std::int32_t height, std::int32_t stride, std::int32_t format, std::int32_t rotation, double timestamp);
std::int32_t mediapipe_task_set_camera(std::int32_t task, std::int32_t camera);
std::int32_t mediapipe_task_get_camera(std::int32_t task);
bool mediapipe_result_is_valid(std::int32_t result);
std::int32_t mediapipe_result_free(std::int32_t result);
gm_structs::MediaPipeResultInfo mediapipe_result_get_info(std::int32_t result);
std::int32_t mediapipe_result_data_count(std::int32_t result, std::int32_t data, std::int32_t item);
std::int32_t mediapipe_result_read(std::int32_t result, std::int32_t data, std::int32_t item, gm::wire::GMBuffer buffer, std::int32_t offset);
std::int32_t mediapipe_result_category_count(std::int32_t result, std::int32_t kind, std::int32_t item);
gm_structs::MediaPipeCategory mediapipe_result_get_category(std::int32_t result, std::int32_t kind, std::int32_t item, std::int32_t rank);
std::int32_t mediapipe_result_read_mask(std::int32_t result, std::int32_t mask, std::int32_t format, gm::wire::GMBuffer buffer, std::int32_t offset);
