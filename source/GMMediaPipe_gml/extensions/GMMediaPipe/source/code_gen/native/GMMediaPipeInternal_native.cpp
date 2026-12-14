// ##### extgen :: Auto-generated file do not edit!! #####

#include "GMMediaPipeInternal_native.h"
#include "GMMediaPipeInternal_exports.h"

using namespace gm_structs;
using namespace gm::wire::codec;

static gm::runtime::DispatchQueue __dispatch_queue;

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMMediaPipe_invocation_handler(char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferWriter __bw{ __ret_buffer, static_cast<size_t>(__ret_buffer_length) };
    return __dispatch_queue.fetch(__bw);
}

static std::queue<gm::wire::GMBuffer> __buffer_queue;

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMMediaPipe_queue_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::wire::GMBuffer __buff{__arg_buffer, static_cast<uint64_t>(__arg_buffer_length)};
    __buffer_queue.push(__buff);

    return 1.0;
}

GMEXPORT char* __EXT_NATIVE__mediapipe_get_version()
{
    static std::string __result;
    __result = mediapipe_get_version();
    return (char*)__result.c_str();
}

GMEXPORT char* __EXT_NATIVE__mediapipe_get_library_version()
{
    static std::string __result;
    __result = mediapipe_get_library_version();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__mediapipe_get_availability()
{
    auto&& __result = mediapipe_get_availability();
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__mediapipe_last_error()
{
    static std::string __result;
    __result = mediapipe_last_error();
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__mediapipe_task_create(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: task_type, type: Int32
    std::int32_t task_type = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: model_path, type: String
    std::string_view model_path = gm::wire::codec::readValue<std::string_view>(__br);

    // field: options, type: optional<struct MediaPipeOptions>
    std::optional<gm_structs::MediaPipeOptions> options = gm::wire::codec::readOptional<gm_structs::MediaPipeOptions>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = mediapipe_task_create(task_type, model_path, options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_task_create_from_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: task_type, type: Int32
    std::int32_t task_type = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: size, type: Int32
    std::int32_t size = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: options, type: optional<struct MediaPipeOptions>
    std::optional<gm_structs::MediaPipeOptions> options = gm::wire::codec::readOptional<gm_structs::MediaPipeOptions>(__br);

    // field: callback, type: Function
    gm::wire::GMFunction callback = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = mediapipe_task_create_from_buffer(task_type, buffer, offset, size, options, callback);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_task_set_listener(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: task, type: Int32
    std::int32_t task = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: listener, type: Function
    gm::wire::GMFunction listener = gm::wire::codec::readFunction(__br, &__dispatch_queue);

    auto&& __result = mediapipe_task_set_listener(task, listener);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_task_clear_listener(double task)
{
    auto&& __result = mediapipe_task_clear_listener(static_cast<std::int32_t>(task));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_task_destroy(double task)
{
    auto&& __result = mediapipe_task_destroy(static_cast<std::int32_t>(task));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_destroy_all()
{
    auto&& __result = mediapipe_destroy_all();
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_task_is_valid(double task)
{
    auto&& __result = mediapipe_task_is_valid(static_cast<std::int32_t>(task));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_task_is_ready(double task)
{
    auto&& __result = mediapipe_task_is_ready(static_cast<std::int32_t>(task));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_task_get_stats(double task, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = mediapipe_task_get_stats(static_cast<std::int32_t>(task));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct MediaPipeStats
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__mediapipe_task_label_count(double task)
{
    auto&& __result = mediapipe_task_label_count(static_cast<std::int32_t>(task));
    return static_cast<double>(__result);
}

GMEXPORT char* __EXT_NATIVE__mediapipe_task_get_label(double task, double index)
{
    static std::string __result;
    __result = mediapipe_task_get_label(static_cast<std::int32_t>(task), static_cast<std::int32_t>(index));
    return (char*)__result.c_str();
}

GMEXPORT double __EXT_NATIVE__mediapipe_detect_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: task, type: Int32
    std::int32_t task = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: width, type: Int32
    std::int32_t width = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: height, type: Int32
    std::int32_t height = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: stride, type: Int32
    std::int32_t stride = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: format, type: Int32
    std::int32_t format = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: rotation, type: Int32
    std::int32_t rotation = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = mediapipe_detect_buffer(task, buffer, offset, width, height, stride, format, rotation);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_submit_buffer(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: task, type: Int32
    std::int32_t task = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: width, type: Int32
    std::int32_t width = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: height, type: Int32
    std::int32_t height = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: stride, type: Int32
    std::int32_t stride = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: format, type: Int32
    std::int32_t format = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: rotation, type: Int32
    std::int32_t rotation = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: timestamp, type: Float64
    double timestamp = gm::wire::codec::readValue<double>(__br);

    auto&& __result = mediapipe_submit_buffer(task, buffer, offset, width, height, stride, format, rotation, timestamp);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_task_set_camera(double task, double camera)
{
    auto&& __result = mediapipe_task_set_camera(static_cast<std::int32_t>(task), static_cast<std::int32_t>(camera));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_task_get_camera(double task)
{
    auto&& __result = mediapipe_task_get_camera(static_cast<std::int32_t>(task));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_result_is_valid(double result)
{
    auto&& __result = mediapipe_result_is_valid(static_cast<std::int32_t>(result));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_result_free(double result)
{
    auto&& __result = mediapipe_result_free(static_cast<std::int32_t>(result));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_result_get_info(double result, char* __ret_buffer, double __ret_buffer_length)
{
    auto&& __result = mediapipe_result_get_info(static_cast<std::int32_t>(result));
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct MediaPipeResultInfo
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__mediapipe_result_data_count(double result, double data, double item)
{
    auto&& __result = mediapipe_result_data_count(static_cast<std::int32_t>(result), static_cast<std::int32_t>(data), static_cast<std::int32_t>(item));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_result_read(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: result, type: Int32
    std::int32_t result = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: data, type: Int32
    std::int32_t data = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: item, type: Int32
    std::int32_t item = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = mediapipe_result_read(result, data, item, buffer, offset);
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_result_category_count(double result, double kind, double item)
{
    auto&& __result = mediapipe_result_category_count(static_cast<std::int32_t>(result), static_cast<std::int32_t>(kind), static_cast<std::int32_t>(item));
    return static_cast<double>(__result);
}

GMEXPORT double __EXT_NATIVE__mediapipe_result_get_category(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: result, type: Int32
    std::int32_t result = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: kind, type: Int32
    std::int32_t kind = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: item, type: Int32
    std::int32_t item = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: rank, type: Int32
    std::int32_t rank = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = mediapipe_result_get_category(result, kind, item, rank);
    gm::byteio::BufferWriter __bw{__ret_buffer, static_cast<size_t>(__ret_buffer_length)};

    // return: __result, type: struct MediaPipeCategory
    gm::wire::codec::writeValue(__bw, __result);
    return 0;
}

GMEXPORT double __EXT_NATIVE__mediapipe_result_read_mask(char* __arg_buffer, double __arg_buffer_length)
{
    gm::byteio::BufferReader __br{__arg_buffer, static_cast<size_t>(__arg_buffer_length)};

    // field: result, type: Int32
    std::int32_t result = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: mask, type: Int32
    std::int32_t mask = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: format, type: Int32
    std::int32_t format = gm::wire::codec::readValue<std::int32_t>(__br);

    // field: buffer, type: Buffer
    gm::wire::GMBuffer buffer = __buffer_queue.front();
    __buffer_queue.pop();

    // field: offset, type: Int32
    std::int32_t offset = gm::wire::codec::readValue<std::int32_t>(__br);

    auto&& __result = mediapipe_result_read_mask(result, mask, format, buffer, offset);
    return static_cast<double>(__result);
}

