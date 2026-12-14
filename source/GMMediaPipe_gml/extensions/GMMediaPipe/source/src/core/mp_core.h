#pragma once
// GMMediaPipe core: tasks, their worker threads and their results. Thread safe; the callbacks run on worker threads
// (the GameMaker side only queues them, extgen delivers them on the game thread).
#include "mp_types.h"

#include <functional>

namespace mpx
{
    struct ReadyInfo
    {
        std::int32_t task = 0;
        std::int32_t task_type = 0;
        Error error;
        double load_ms = 0.0;
    };

    struct FrameInfo
    {
        std::int32_t task = 0;
        std::int32_t task_type = 0;
        Error error;                           // Ok: result is set
        std::shared_ptr<const Result> result;
        double timestamp = 0.0;
        int image_width = 0;
        int image_height = 0;
        int rotation = 0;
        bool mirrored = false;
        double inference_ms = 0.0;
    };

    struct Stats
    {
        std::int32_t submitted = 0, processed = 0, dropped = 0, failed = 0;
        bool working = false;
        double last_ms = 0.0, average_ms = 0.0;
    };

    using ReadyCallback = std::function<void(const ReadyInfo&)>;
    using FrameCallback = std::function<void(const FrameInfo&)>;

    // Pixels for detect / submit. They are only read during the call.
    struct PixelSource
    {
        const std::uint8_t* data = nullptr;
        std::size_t size = 0;
        int width = 0, height = 0, stride = 0;
        std::int32_t format = Rgba8;
        int rotation = 0;
    };

    namespace core
    {
        // Loads the model from memory (model) or from path on the worker thread. Returns a handle > 0 or a Status < 0.
        // on_ready is called exactly once, unless create itself returns an error (then never).
        std::int32_t create(std::int32_t type, const std::string& path, ModelBytes model, const Options& options, ReadyCallback on_ready);
        std::int32_t set_listener(std::int32_t task, FrameCallback listener);
        std::int32_t destroy(std::int32_t task);
        void destroy_all();
        bool is_valid(std::int32_t task);
        bool is_ready(std::int32_t task);
        Stats stats(std::int32_t task);
        std::vector<std::string> labels(std::int32_t task);

        std::int32_t detect(std::int32_t task, const PixelSource& src);                    // result handle or Status < 0
        std::int32_t submit(std::int32_t task, const PixelSource& src, double timestamp);  // Status
        std::int32_t set_camera(std::int32_t task, std::int32_t camera);                   // GMCamera handle, 0 = none
        std::int32_t get_camera(std::int32_t task);

        std::shared_ptr<const Result> result(std::int32_t handle);  // null when gone
        std::int32_t free_result(std::int32_t handle);

        std::string last_error();
        std::int32_t fail(std::int32_t status, std::string message);  // remembers the message, returns status
        void clear_error();
    }  // namespace core
}  // namespace mpx
