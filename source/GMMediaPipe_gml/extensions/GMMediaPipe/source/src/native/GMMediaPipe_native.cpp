// GMMediaPipe: the GML functions of spec.gmidl on top of src/core. The same file on every native platform.
#include "GMMediaPipe_native.h"

#include "core/mp_core.h"

#include <algorithm>
#include <cmath>
#include <cstring>

using gm::wire::GMBuffer;
using gm::wire::GMFunction;

namespace
{
    constexpr const char* kVersion = "1.0.0";

    // A real from GML -> a whole number. NaN and out-of-range values become -1, which every check refuses.
    std::int32_t to_int(double v)
    {
        return std::isfinite(v) && std::fabs(v) < 2.0e9 ? static_cast<std::int32_t>(v) : -1;
    }

    std::vector<std::string> split_names(const std::string& s)
    {
        std::vector<std::string> out;
        std::size_t i = 0;
        while (i <= s.size())
        {
            std::size_t j = s.find(',', i);
            if (j == std::string::npos) j = s.size();
            std::size_t a = i, b = j;
            while (a < b && s[a] == ' ') ++a;
            while (b > a && s[b - 1] == ' ') --b;
            if (b > a) out.push_back(s.substr(a, b - a));
            i = j + 1;
        }
        return out;
    }

    mpx::Options read_options(std::int32_t type, const std::optional<gm_structs::MediaPipeOptions>& in)
    {
        mpx::Options o;
        if (type == mpx::ObjectDetector) o.max_results = 5;
        if (!in) return o;
        if (in->mode) o.mode = to_int(*in->mode);
        if (in->delegate) o.delegate = to_int(*in->delegate);
        if (in->max_results) o.max_results = to_int(*in->max_results);
        if (in->min_detection_confidence) o.min_detection = static_cast<float>(*in->min_detection_confidence);
        if (in->min_presence_confidence) o.min_presence = static_cast<float>(*in->min_presence_confidence);
        if (in->min_tracking_confidence) o.min_tracking = static_cast<float>(*in->min_tracking_confidence);
        if (in->min_suppression_threshold) o.min_suppression = static_cast<float>(*in->min_suppression_threshold);
        o.blendshapes = in->blendshapes.value_or(false);
        o.transforms = in->transforms.value_or(false);
        o.pose_masks = in->pose_masks.value_or(false);
        o.confidence_masks = in->confidence_masks.value_or(true);
        o.category_mask = in->category_mask.value_or(false);
        if (in->allow) o.allow = split_names(*in->allow);
        if (in->deny) o.deny = split_names(*in->deny);
        return o;
    }

    mpx::ReadyCallback ready_callback(const GMFunction& callback)
    {
        if (!callback) return nullptr;
        return [callback](const mpx::ReadyInfo& i) {
            gm_structs::MediaPipeTaskInfo t{};
            t.task = i.task;
            t.task_type = i.task_type;
            t.success = !i.error;
            t.status = i.error.status;
            t.error_message = i.error.message;
            t.load_ms = i.load_ms;
            callback.call(t);
        };
    }

    gm_structs::MediaPipeResultInfo describe(const mpx::Result& r)
    {
        gm_structs::MediaPipeResultInfo i{};
        i.task = r.task;
        i.result = r.handle;
        i.task_type = r.task_type;
        i.success = true;
        i.status = mpx::Ok;
        i.item_count = static_cast<std::int32_t>(r.items.size());
        i.landmark_count = r.items.empty() ? 0 : static_cast<std::int32_t>(r.items[0].landmarks.size() / mpx::kLandmarkFloats);
        i.mask_count = static_cast<std::int32_t>(r.masks.size());
        i.has_category_mask = !r.category_mask.empty();
        i.mask_width = r.mask_width;
        i.mask_height = r.mask_height;
        i.image_width = r.image_width;
        i.image_height = r.image_height;
        i.rotation = r.rotation;
        i.mirrored = r.mirrored;
        i.timestamp = r.timestamp;
        i.inference_ms = r.inference_ms;
        return i;
    }

    // A picture inside a GML buffer. false: the offset is outside the buffer
    bool pixel_source(const GMBuffer& b, std::int32_t offset, std::int32_t width, std::int32_t height, std::int32_t stride,
                      std::int32_t format, std::int32_t rotation, mpx::PixelSource& s)
    {
        if (!b.data() || offset < 0 || static_cast<std::uint64_t>(offset) > b.length()) return false;
        s.data = reinterpret_cast<const std::uint8_t*>(b.data()) + offset;
        s.size = static_cast<std::size_t>(b.length()) - static_cast<std::size_t>(offset);
        s.width = width;
        s.height = height;
        s.stride = stride;
        s.format = format;
        s.rotation = rotation;
        return true;
    }

    std::int32_t bad_offset() { return mpx::core::fail(mpx::BufferTooSmall, "the offset is outside the buffer, or the buffer does not exist"); }
    std::int32_t no_result() { return mpx::core::fail(mpx::InvalidHandle, "not a result, or it was replaced by newer ones"); }

    // The floats of one kind of data of one item. nullptr: the error is in status
    const std::vector<float>* floats_of(const mpx::Result& r, std::int32_t data, std::int32_t item, std::vector<float>& scratch, std::int32_t& status)
    {
        if (data < 0 || data >= mpx::DataCount)
        {
            status = mpx::core::fail(mpx::InvalidArgument, "data must be a MediaPipeData value");
            return nullptr;
        }
        if (item < 0 || static_cast<std::size_t>(item) >= r.items.size())
        {
            status = mpx::core::fail(mpx::OutOfRange, "the result has " + std::to_string(r.items.size()) + " items, not number " + std::to_string(item));
            return nullptr;
        }
        const mpx::Item& i = r.items[static_cast<std::size_t>(item)];
        const std::vector<float>* v = &scratch;
        switch (data)
        {
        case mpx::Landmarks: v = &i.landmarks; break;
        case mpx::WorldLandmarks: v = &i.world; break;
        case mpx::Transform: v = &i.transform; break;
        case mpx::Box: v = &i.box; break;
        case mpx::Keypoints: v = &i.keypoints; break;
        default:
            for (const mpx::Category& c : i.blendshapes) scratch.push_back(c.score);
            break;
        }
        if (v->empty())
        {
            status = mpx::core::fail(mpx::NoData, "the result has no data of that kind (is it switched on in the task's options?)");
            return nullptr;
        }
        status = mpx::Ok;
        return v;
    }

    const std::vector<mpx::Category>* categories_of(const mpx::Result& r, std::int32_t kind, std::int32_t item)
    {
        if (item < 0 || static_cast<std::size_t>(item) >= r.items.size()) return nullptr;
        const mpx::Item& i = r.items[static_cast<std::size_t>(item)];
        switch (kind)
        {
        case mpx::Handedness: return &i.handedness;
        case mpx::Gesture: return &i.gestures;
        case mpx::Object: return &i.objects;
        case mpx::Blendshape: return &i.blendshapes;
        default: return nullptr;
        }
    }

    std::uint8_t to8(float v) { return static_cast<std::uint8_t>(std::min(1.0f, std::max(0.0f, v)) * 255.0f + 0.5f); }
}  // namespace

// =====================================================================================================================
// Library
// =====================================================================================================================

std::string mediapipe_get_version() { return kVersion; }

std::string mediapipe_get_library_version() { return mpx::platform::library_version(); }

std::int32_t mediapipe_get_availability()
{
    if (mpx::Error e = mpx::platform::availability()) return mpx::core::fail(e.status, e.message);
    mpx::core::clear_error();
    return mpx::Ok;
}

std::string mediapipe_last_error() { return mpx::core::last_error(); }

// =====================================================================================================================
// Tasks
// =====================================================================================================================

std::int32_t mediapipe_task_create(std::int32_t task_type, std::string_view model_path,
                                   const std::optional<gm_structs::MediaPipeOptions>& options, const GMFunction& callback)
{
    return mpx::core::create(task_type, std::string(model_path), nullptr, read_options(task_type, options), ready_callback(callback));
}

std::int32_t mediapipe_task_create_from_buffer(std::int32_t task_type, GMBuffer buffer, std::int32_t offset, std::int32_t size,
                                               const std::optional<gm_structs::MediaPipeOptions>& options, const GMFunction& callback)
{
    if (!buffer.data() || offset < 0 || size <= 0 || static_cast<std::uint64_t>(offset) + static_cast<std::uint64_t>(size) > buffer.length())
        return mpx::core::fail(mpx::BufferTooSmall, "the offset and size do not fit in the buffer");
    const auto* p = reinterpret_cast<const std::uint8_t*>(buffer.data()) + offset;
    auto model = std::make_shared<const std::vector<std::uint8_t>>(p, p + size);
    return mpx::core::create(task_type, "", std::move(model), read_options(task_type, options), ready_callback(callback));
}

std::int32_t mediapipe_task_set_listener(std::int32_t task, const GMFunction& listener)
{
    if (!listener) return mpx::core::set_listener(task, nullptr);
    return mpx::core::set_listener(task, [listener](const mpx::FrameInfo& f) {
        if (!f.error && f.result)
        {
            listener.call(describe(*f.result));
            return;
        }
        gm_structs::MediaPipeResultInfo i{};
        i.task = f.task;
        i.task_type = f.task_type;
        i.status = f.error.status;
        i.error_message = f.error.message;
        i.image_width = f.image_width;
        i.image_height = f.image_height;
        i.rotation = f.rotation;
        i.mirrored = f.mirrored;
        i.timestamp = f.timestamp;
        i.inference_ms = f.inference_ms;
        listener.call(i);
    });
}

std::int32_t mediapipe_task_clear_listener(std::int32_t task) { return mpx::core::set_listener(task, nullptr); }

std::int32_t mediapipe_task_destroy(std::int32_t task) { return mpx::core::destroy(task); }

std::int32_t mediapipe_destroy_all()
{
    mpx::core::destroy_all();
    return mpx::Ok;
}

bool mediapipe_task_is_valid(std::int32_t task) { return mpx::core::is_valid(task); }

bool mediapipe_task_is_ready(std::int32_t task) { return mpx::core::is_ready(task); }

gm_structs::MediaPipeStats mediapipe_task_get_stats(std::int32_t task)
{
    const mpx::Stats s = mpx::core::stats(task);
    gm_structs::MediaPipeStats o{};
    o.submitted = s.submitted;
    o.processed = s.processed;
    o.dropped = s.dropped;
    o.failed = s.failed;
    o.working = s.working;
    o.last_ms = s.last_ms;
    o.average_ms = s.average_ms;
    return o;
}

std::int32_t mediapipe_task_label_count(std::int32_t task) { return static_cast<std::int32_t>(mpx::core::labels(task).size()); }

std::string mediapipe_task_get_label(std::int32_t task, std::int32_t index)
{
    const std::vector<std::string> l = mpx::core::labels(task);
    return index >= 0 && static_cast<std::size_t>(index) < l.size() ? l[static_cast<std::size_t>(index)] : std::string();
}

// =====================================================================================================================
// Pictures in
// =====================================================================================================================

std::int32_t mediapipe_detect_buffer(std::int32_t task, GMBuffer buffer, std::int32_t offset, std::int32_t width, std::int32_t height,
                                     std::int32_t stride, std::int32_t format, std::int32_t rotation)
{
    mpx::PixelSource s;
    if (!pixel_source(buffer, offset, width, height, stride, format, rotation, s)) return bad_offset();
    return mpx::core::detect(task, s);
}

std::int32_t mediapipe_submit_buffer(std::int32_t task, GMBuffer buffer, std::int32_t offset, std::int32_t width, std::int32_t height,
                                     std::int32_t stride, std::int32_t format, std::int32_t rotation, double timestamp)
{
    mpx::PixelSource s;
    if (!pixel_source(buffer, offset, width, height, stride, format, rotation, s)) return bad_offset();
    return mpx::core::submit(task, s, timestamp);
}

std::int32_t mediapipe_task_set_camera(std::int32_t task, std::int32_t camera) { return mpx::core::set_camera(task, camera); }

std::int32_t mediapipe_task_get_camera(std::int32_t task) { return mpx::core::get_camera(task); }

// =====================================================================================================================
// Results out
// =====================================================================================================================

bool mediapipe_result_is_valid(std::int32_t result) { return mpx::core::result(result) != nullptr; }

std::int32_t mediapipe_result_free(std::int32_t result) { return mpx::core::free_result(result); }

gm_structs::MediaPipeResultInfo mediapipe_result_get_info(std::int32_t result)
{
    if (const auto r = mpx::core::result(result))
    {
        mpx::core::clear_error();
        return describe(*r);
    }
    gm_structs::MediaPipeResultInfo i{};
    i.status = no_result();
    i.error_message = mpx::core::last_error();
    return i;
}

std::int32_t mediapipe_result_data_count(std::int32_t result, std::int32_t data, std::int32_t item)
{
    const auto r = mpx::core::result(result);
    if (!r) return no_result();
    std::vector<float> scratch;
    std::int32_t status = mpx::Ok;
    const auto* v = floats_of(*r, data, item, scratch, status);
    if (!v) return status;
    mpx::core::clear_error();
    return static_cast<std::int32_t>(v->size());
}

std::int32_t mediapipe_result_read(std::int32_t result, std::int32_t data, std::int32_t item, GMBuffer buffer, std::int32_t offset)
{
    const auto r = mpx::core::result(result);
    if (!r) return no_result();
    std::vector<float> scratch;
    std::int32_t status = mpx::Ok;
    const auto* v = floats_of(*r, data, item, scratch, status);
    if (!v) return status;
    if (!buffer.data() || offset < 0) return bad_offset();
    const std::size_t bytes = v->size() * sizeof(float);
    if (static_cast<std::uint64_t>(offset) + bytes > buffer.length())
        return mpx::core::fail(mpx::BufferTooSmall, "the data takes " + std::to_string(bytes) + " bytes from the offset");
    std::memcpy(reinterpret_cast<std::uint8_t*>(buffer.data()) + offset, v->data(), bytes);
    mpx::core::clear_error();
    return static_cast<std::int32_t>(v->size());
}

std::int32_t mediapipe_result_category_count(std::int32_t result, std::int32_t kind, std::int32_t item)
{
    const auto r = mpx::core::result(result);
    if (!r) return no_result();
    const auto* c = categories_of(*r, kind, item);
    if (!c) return mpx::core::fail(mpx::OutOfRange, "no such item or MediaPipeCategoryKind");
    mpx::core::clear_error();
    return static_cast<std::int32_t>(c->size());
}

gm_structs::MediaPipeCategory mediapipe_result_get_category(std::int32_t result, std::int32_t kind, std::int32_t item, std::int32_t rank)
{
    gm_structs::MediaPipeCategory o{};
    o.category_index = -1;
    const auto r = mpx::core::result(result);
    if (!r)
    {
        no_result();
        return o;
    }
    const auto* c = categories_of(*r, kind, item);
    if (!c || rank < 0 || static_cast<std::size_t>(rank) >= c->size()) return o;
    const mpx::Category& k = (*c)[static_cast<std::size_t>(rank)];
    o.found = true;
    o.category_index = k.index;
    o.score = k.score;
    o.category_name = k.name;
    return o;
}

std::int32_t mediapipe_result_read_mask(std::int32_t result, std::int32_t mask, std::int32_t format, GMBuffer buffer, std::int32_t offset)
{
    const auto r = mpx::core::result(result);
    if (!r) return no_result();
    if (format < 0 || format >= mpx::MaskFormatCount) return mpx::core::fail(mpx::InvalidArgument, "format must be a MediaPipeMaskFormat value");
    if (r->masks.empty() && r->category_mask.empty()) return mpx::core::fail(mpx::NoData, "the result has no masks");
    if (mask == -1 && r->category_mask.empty()) return mpx::core::fail(mpx::NoData, "the task was not asked for a category mask");
    if (mask < -1 || (mask >= 0 && static_cast<std::size_t>(mask) >= r->masks.size()))
        return mpx::core::fail(mpx::OutOfRange, "the result has " + std::to_string(r->masks.size()) + " masks");
    const std::size_t n = static_cast<std::size_t>(r->mask_width) * static_cast<std::size_t>(r->mask_height);
    const std::size_t bytes = n * (format == mpx::MaskGray8 ? 1u : 4u);
    if (!buffer.data() || offset < 0) return bad_offset();
    if (static_cast<std::uint64_t>(offset) + bytes > buffer.length())
        return mpx::core::fail(mpx::BufferTooSmall, "the mask takes " + std::to_string(bytes) + " bytes from the offset");

    std::uint8_t* d = reinterpret_cast<std::uint8_t*>(buffer.data()) + offset;
    const std::uint8_t* cat = mask == -1 ? r->category_mask.data() : nullptr;
    const float* conf = mask == -1 ? nullptr : r->masks[static_cast<std::size_t>(mask)].data();
    if (format == mpx::MaskFloat32)
        for (std::size_t i = 0; i < n; ++i)
        {
            const float v = cat ? static_cast<float>(cat[i]) : conf[i];
            std::memcpy(d + i * 4, &v, 4);
        }
    else if (format == mpx::MaskGray8)
        for (std::size_t i = 0; i < n; ++i) d[i] = cat ? cat[i] : to8(conf[i]);
    else
        for (std::size_t i = 0; i < n; ++i, d += 4)
        {
            d[0] = d[1] = d[2] = 255;
            d[3] = cat ? cat[i] : to8(conf[i]);
        }
    mpx::core::clear_error();
    return static_cast<std::int32_t>(bytes);
}
