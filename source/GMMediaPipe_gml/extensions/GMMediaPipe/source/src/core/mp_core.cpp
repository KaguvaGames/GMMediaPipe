#include "mp_core.h"
#include "mp_camera.h"
#include "mp_image.h"

#include <atomic>
#include <chrono>
#include <condition_variable>
#include <cstdio>
#include <deque>
#include <map>
#include <mutex>
#include <thread>
#include <unordered_map>

namespace mpx
{
    bool read_whole_file(const std::string& path, std::vector<std::uint8_t>& out)
    {
#ifdef _WIN32
        // UTF-8 -> UTF-16 by hand: no windows.h in the core
        std::wstring w;
        for (std::size_t i = 0; i < path.size();)
        {
            const unsigned char c = static_cast<unsigned char>(path[i++]);
            int n = c < 0x80 ? 0 : (c >= 0xF0 ? 3 : (c >= 0xE0 ? 2 : 1));
            unsigned cp = n == 0 ? c : (n == 3 ? c & 0x07u : (n == 2 ? c & 0x0Fu : c & 0x1Fu));
            for (; n > 0 && i < path.size(); --n, ++i) cp = (cp << 6) | (static_cast<unsigned char>(path[i]) & 0x3Fu);
            if (cp >= 0x10000)
            {
                cp -= 0x10000;
                w += static_cast<wchar_t>(0xD800 + (cp >> 10));
                w += static_cast<wchar_t>(0xDC00 + (cp & 0x3FF));
            }
            else w += static_cast<wchar_t>(cp);
        }
        std::FILE* f = nullptr;
        if (_wfopen_s(&f, w.c_str(), L"rb") != 0) f = nullptr;
#else
        std::FILE* f = std::fopen(path.c_str(), "rb");
#endif
        if (!f) return false;
        bool ok = std::fseek(f, 0, SEEK_END) == 0;
        const long size = ok ? std::ftell(f) : -1;
        ok = size >= 0 && std::fseek(f, 0, SEEK_SET) == 0;
        if (ok)
        {
            out.resize(static_cast<std::size_t>(size));
            ok = out.empty() || std::fread(out.data(), 1, out.size(), f) == out.size();
        }
        std::fclose(f);
        return ok;
    }

    namespace
    {
        using Clock = std::chrono::steady_clock;
        double ms_since(Clock::time_point t) { return std::chrono::duration<double, std::milli>(Clock::now() - t).count(); }

        constexpr std::size_t kMaxTasks = 64;
        constexpr std::size_t kResultsPerTask = 8;

        std::mutex g_error_mutex;
        std::string g_error;

        std::atomic<std::int32_t> g_next_handle{ 1 };
        std::int32_t next_handle()
        {
            std::int32_t h = g_next_handle.fetch_add(1);
            if (h <= 0)  // wrapped around after 2^31 handles
            {
                g_next_handle.store(2);
                h = 1;
            }
            return h;
        }

        // ---- results: every task keeps its newest ones --------------------------------------------------------------
        std::mutex g_results_mutex;
        std::unordered_map<std::int32_t, std::shared_ptr<const Result>> g_results;
        std::unordered_map<std::int32_t, std::deque<std::int32_t>> g_results_of;  // task -> handles, oldest first

        void keep_result(std::int32_t task, const std::shared_ptr<Result>& r)
        {
            r->handle = next_handle();
            std::lock_guard<std::mutex> lock(g_results_mutex);
            g_results[r->handle] = r;
            std::deque<std::int32_t>& q = g_results_of[task];
            q.push_back(r->handle);
            while (q.size() > kResultsPerTask)
            {
                g_results.erase(q.front());
                q.pop_front();
            }
        }

        void drop_results(std::int32_t task)
        {
            std::lock_guard<std::mutex> lock(g_results_mutex);
            auto it = g_results_of.find(task);
            if (it == g_results_of.end()) return;
            for (std::int32_t h : it->second) g_results.erase(h);
            g_results_of.erase(it);
        }

        // ---- a task -------------------------------------------------------------------------------------------------
        // One worker thread per task: it loads the model, then (Live mode) analyses the newest frame. Image tasks use
        // the thread only for loading; detect() runs on the caller's thread under engine_mutex.
        struct Task
        {
            std::int32_t handle = 0;
            std::int32_t type = 0;
            Options options;
            std::string path;
            ModelBytes model;
            ReadyCallback on_ready;

            std::mutex engine_mutex;         // engine, label_list
            Image upright, stretched;  // under engine_mutex, kept for their memory
            std::unique_ptr<Engine> engine;
            std::vector<std::string> label_list;

            std::mutex mutex;                // everything below
            std::condition_variable wake;
            FrameCallback listener;
            std::unique_ptr<Frame> waiting;  // the newest frame
            std::unique_ptr<Frame> spare;    // a used frame's memory, for the next one
            bool stop = false;
            bool busy = false;
            std::int32_t camera = 0;         // GMCamera handle the worker reads from, 0 = none
            std::uint64_t camera_frame = 0;  // the last frame taken from it
            Stats stats;
            double total_ms = 0.0;

            std::atomic<bool> ready{ false };
            std::int64_t last_engine_time = -1;  // worker thread only
            std::int64_t time_offset = 0;        // worker thread only
            std::thread thread;

            Error load()
            {
                if (!model)
                {
                    auto bytes = std::make_shared<std::vector<std::uint8_t>>();
                    if (!read_whole_file(path, *bytes) && !platform::read_file(path, *bytes))
                        return { ModelNotFound, "model file not found: " + path };
                    model = std::move(bytes);
                }
                if (model->size() < 8) return { ModelInvalid, "the model is empty or damaged" };
                std::unique_ptr<Engine> e = platform::make_engine();
                if (!e) return { NotSupported, "MediaPipe is not available on this platform" };
                if (Error err = e->create(type, model, options)) return err;
                std::lock_guard<std::mutex> lock(engine_mutex);
                label_list = e->labels();
                engine = std::move(e);
                return {};
            }

            bool stopping()
            {
                std::lock_guard<std::mutex> lock(mutex);
                return stop;
            }

            void run()
            {
                const Clock::time_point t0 = Clock::now();
                ReadyInfo info;
                info.task = handle;
                info.task_type = type;
                info.error = load();
                if (stopping()) info.error = { Cancelled, "the task was destroyed while it was loading" };
                info.load_ms = ms_since(t0);
                if (!info.error) ready = true;
                if (on_ready) on_ready(info);
                on_ready = nullptr;
                if (!info.error && options.mode == ModeLive) live_loop();
            }

            void live_loop()
            {
                for (;;)
                {
                    std::unique_ptr<Frame> frame;
                    std::int32_t cam = 0;
                    std::uint64_t cam_frame = 0;
                    {
                        std::unique_lock<std::mutex> lock(mutex);
                        busy = false;
                        wake.wait(lock, [this] { return stop || waiting || camera != 0; });
                        if (stop) return;
                        if (waiting) frame = std::move(waiting);
                        else
                        {
                            cam = camera;
                            cam_frame = camera_frame;
                            frame = std::move(spare);
                        }
                        busy = cam == 0;
                    }
                    if (cam != 0)
                    {
                        if (!frame) frame = std::make_unique<Frame>();
                        const std::int32_t r = camera_take(cam, cam_frame, 50, platform::image_channels(), *frame);
                        FrameCallback cb;
                        {
                            std::lock_guard<std::mutex> lock(mutex);
                            if (stop) return;
                            const bool same = camera == cam;
                            if (same && r == Ok) camera_frame = cam_frame;
                            if (same && r == CameraNotFound) camera = 0;
                            if (!same || r != Ok)
                            {
                                spare = std::move(frame);
                                if (same && r == CameraNotFound) cb = listener;
                            }
                            else
                            {
                                busy = true;
                                ++stats.submitted;
                            }
                        }
                        if (cb)
                        {
                            FrameInfo lost;
                            lost.task = handle;
                            lost.task_type = type;
                            lost.error = { CameraNotFound, "the camera was closed" };
                            cb(lost);
                        }
                        if (!frame) continue;
                    }
                    // MediaPipe wants times that always go up, also when the clock of the frames changes
                    std::int64_t t = static_cast<std::int64_t>(frame->timestamp) + time_offset;
                    if (t <= last_engine_time)
                    {
                        const std::int64_t next = last_engine_time + (last_engine_time - t > 1000 ? 33 : 1);
                        time_offset += next - t;
                        t = next;
                    }
                    last_engine_time = t;

                    FrameInfo info;
                    info.error = analyse(*frame, t, info.result, info.inference_ms);
                    info.task = handle;
                    info.task_type = type;
                    info.timestamp = frame->timestamp;
                    info.image_width = frame->width;
                    info.image_height = frame->height;
                    info.rotation = frame->rotation;
                    info.mirrored = frame->mirrored;
                    FrameCallback cb;
                    {
                        std::lock_guard<std::mutex> lock(mutex);
                        spare = std::move(frame);
                        if (stop) return;
                        cb = listener;
                    }
                    if (cb) cb(info);
                }
            }

            Error analyse(const Frame& frame, std::int64_t time, std::shared_ptr<const Result>& out, double& ms)
            {
                auto r = std::make_shared<Result>();
                const Clock::time_point t0 = Clock::now();
                Error err;
                {
                    std::lock_guard<std::mutex> lock(engine_mutex);
                    if (!engine) return { InvalidHandle, "the task was destroyed" };
                    if (frame.rotation != 0) turn_upright(frame.image, frame.rotation, upright);
                    const Image* image = frame.rotation != 0 ? &upright : &frame.image;
                    if ((type == ImageSegmenter || (type == PoseLandmarker && options.pose_masks)) && ((image->width | image->height) & 3) != 0)
                    {
                        to_multiple_of_4(*image, stretched);
                        image = &stretched;
                    }
                    err = engine->run(*image, time, *r);
                }
                ms = ms_since(t0);
                {
                    std::lock_guard<std::mutex> lock(mutex);
                    if (err) ++stats.failed;
                    else
                    {
                        ++stats.processed;
                        stats.last_ms = ms;
                        total_ms += ms;
                        stats.average_ms = total_ms / stats.processed;
                    }
                    if (stop) return { Cancelled, "the task was destroyed" };
                }
                if (err) return err;
                turn_results_back(*r, frame.rotation);
                if (type != PoseLandmarker)  // only the pose model says whether a landmark can be seen
                    for (Item& it : r->items)
                        for (std::vector<float>* v : { &it.landmarks, &it.world })
                            for (std::size_t i = 3; i + 1 < v->size(); i += kLandmarkFloats) (*v)[i] = (*v)[i + 1] = 1.0f;
                if (type == ImageSegmenter)
                {
                    if (options.category_mask) make_category_mask(*r);
                    if (!options.confidence_masks) r->masks.clear();
                }
                r->task = handle;
                r->task_type = type;
                r->image_width = frame.width;
                r->image_height = frame.height;
                r->rotation = frame.rotation;
                r->mirrored = frame.mirrored;
                r->timestamp = frame.timestamp;
                r->inference_ms = ms;
                keep_result(handle, r);
                out = r;
                return {};
            }
        };

        std::mutex g_tasks_mutex;
        std::map<std::int32_t, std::shared_ptr<Task>> g_tasks;

        std::shared_ptr<Task> find(std::int32_t handle)
        {
            std::lock_guard<std::mutex> lock(g_tasks_mutex);
            auto it = g_tasks.find(handle);
            return it == g_tasks.end() ? nullptr : it->second;
        }

        // Waits for the analysis (or the loading) in progress: nothing runs in the extension afterwards
        void shut_down(const std::shared_ptr<Task>& t)
        {
            {
                std::lock_guard<std::mutex> lock(t->mutex);
                t->stop = true;
                t->listener = nullptr;
                t->waiting.reset();
            }
            t->wake.notify_all();
            if (t->thread.joinable()) t->thread.join();
            t->ready = false;
            {
                std::lock_guard<std::mutex> lock(t->engine_mutex);
                t->engine.reset();
            }
            drop_results(t->handle);
        }

        // Checks a picture and converts it into frame. Ok or a Status
        std::int32_t take_picture(const PixelSource& s, Frame& frame)
        {
            const std::size_t need = image_bytes(s.width, s.height, s.stride, s.format);
            if (need == 0)
                return core::fail(InvalidArgument, "bad picture: " + std::to_string(s.width) + " x " + std::to_string(s.height) +
                                                       ", stride " + std::to_string(s.stride) + ", format " + std::to_string(s.format));
            if (s.rotation % 90 != 0) return core::fail(InvalidArgument, "rotation must be 0, 90, 180 or 270");
            if (!s.data || s.size < need)
                return core::fail(BufferTooSmall, "the picture needs " + std::to_string(need) + " bytes, the buffer has " +
                                                      std::to_string(s.data ? s.size : 0) + " from the offset");
            convert_image(s.data, s.width, s.height, s.stride, s.format, platform::image_channels(), frame.image);
            frame.width = s.width;
            frame.height = s.height;
            frame.rotation = ((s.rotation % 360) + 360) % 360;
            frame.mirrored = false;
            return Ok;
        }
    }  // namespace

    namespace core
    {
        std::string last_error()
        {
            std::lock_guard<std::mutex> lock(g_error_mutex);
            return g_error;
        }

        std::int32_t fail(std::int32_t status, std::string message)
        {
            std::lock_guard<std::mutex> lock(g_error_mutex);
            g_error = std::move(message);
            return status;
        }

        void clear_error()
        {
            std::lock_guard<std::mutex> lock(g_error_mutex);
            g_error.clear();
        }

        std::int32_t create(std::int32_t type, const std::string& path, ModelBytes model, const Options& o, ReadyCallback on_ready)
        {
            if (type < 0 || type >= TaskTypeCount) return fail(InvalidArgument, "unknown task type " + std::to_string(type));
            if (!model && path.empty()) return fail(InvalidArgument, "the model path is empty");
            if (o.mode != ModeImage && o.mode != ModeLive) return fail(InvalidArgument, "mode must be a MediaPipeMode value");
            if (o.delegate != DelegateCpu && o.delegate != DelegateGpu)
                return fail(InvalidArgument, "delegate must be a MediaPipeDelegate value");
            if (o.max_results < 1 || o.max_results > 1000) return fail(InvalidArgument, "max_results must be between 1 and 1000");
            for (float v : { o.min_detection, o.min_presence, o.min_tracking, o.min_suppression })
                if (!(v >= 0.0f && v <= 1.0f)) return fail(InvalidArgument, "confidences must be between 0 and 1");
            if (!o.allow.empty() && !o.deny.empty()) return fail(InvalidArgument, "use allow or deny, not both");
            if (type == ImageSegmenter && !o.confidence_masks && !o.category_mask)
                return fail(InvalidArgument, "the segmenter needs confidence_masks or category_mask");
            if (Error a = platform::availability()) return fail(a.status, a.message);

            auto t = std::make_shared<Task>();
            t->type = type;
            t->path = path;
            t->model = std::move(model);
            t->options = o;
            t->on_ready = std::move(on_ready);
            {
                std::lock_guard<std::mutex> lock(g_tasks_mutex);
                if (g_tasks.size() >= kMaxTasks) return fail(TooMany, "64 tasks exist already");
                t->handle = next_handle();
                g_tasks[t->handle] = t;
            }
            Task* raw = t.get();  // shut_down joins the thread before the task can be freed
            t->thread = std::thread([raw] { raw->run(); });
            clear_error();
            return t->handle;
        }

        std::int32_t set_listener(std::int32_t task, FrameCallback listener)
        {
            auto t = find(task);
            if (!t) return fail(InvalidHandle, "not a task");
            if (listener && t->options.mode != ModeLive) return fail(WrongMode, "only Live tasks have a listener");
            std::lock_guard<std::mutex> lock(t->mutex);
            t->listener = std::move(listener);
            clear_error();
            return Ok;
        }

        std::int32_t destroy(std::int32_t task)
        {
            std::shared_ptr<Task> t;
            {
                std::lock_guard<std::mutex> lock(g_tasks_mutex);
                auto it = g_tasks.find(task);
                if (it == g_tasks.end()) return fail(InvalidHandle, "not a task");
                t = it->second;
                g_tasks.erase(it);
            }
            shut_down(t);
            clear_error();
            return Ok;
        }

        void destroy_all()
        {
            std::map<std::int32_t, std::shared_ptr<Task>> all;
            {
                std::lock_guard<std::mutex> lock(g_tasks_mutex);
                all.swap(g_tasks);
            }
            for (auto& kv : all) shut_down(kv.second);
        }

        bool is_valid(std::int32_t task) { return find(task) != nullptr; }

        bool is_ready(std::int32_t task)
        {
            auto t = find(task);
            return t && t->ready;
        }

        Stats stats(std::int32_t task)
        {
            auto t = find(task);
            if (!t) return {};
            std::lock_guard<std::mutex> lock(t->mutex);
            Stats s = t->stats;
            s.working = t->busy || t->waiting != nullptr;
            return s;
        }

        std::vector<std::string> labels(std::int32_t task)
        {
            auto t = find(task);
            if (!t || !t->ready) return {};
            std::lock_guard<std::mutex> lock(t->engine_mutex);
            return t->label_list;
        }

        std::int32_t detect(std::int32_t task, const PixelSource& src)
        {
            auto t = find(task);
            if (!t) return fail(InvalidHandle, "not a task");
            if (t->options.mode != ModeImage) return fail(WrongMode, "this is a Live task: use submit");
            if (!t->ready) return fail(NotReady, "the task is still loading, or its model failed to load");
            Frame frame;
            if (std::int32_t s = take_picture(src, frame)) return s;
            {
                std::lock_guard<std::mutex> lock(t->mutex);
                ++t->stats.submitted;
            }
            std::shared_ptr<const Result> r;
            double ms = 0.0;
            if (Error e = t->analyse(frame, 0, r, ms)) return fail(e.status, e.message);
            clear_error();
            return r->handle;
        }

        std::int32_t submit(std::int32_t task, const PixelSource& src, double timestamp)
        {
            auto t = find(task);
            if (!t) return fail(InvalidHandle, "not a task");
            if (t->options.mode != ModeLive) return fail(WrongMode, "this is an Image task: use detect");
            if (!t->ready) return fail(NotReady, "the task is still loading, or its model failed to load");
            if (!(timestamp >= 0.0 && timestamp < 9.0e15)) return fail(InvalidArgument, "timestamp must be a time in ms, 0 or more");
            std::unique_ptr<Frame> frame;
            {
                std::lock_guard<std::mutex> lock(t->mutex);
                frame = std::move(t->spare);
            }
            if (!frame) frame = std::make_unique<Frame>();
            if (std::int32_t s = take_picture(src, *frame)) return s;
            frame->timestamp = timestamp;
            {
                std::lock_guard<std::mutex> lock(t->mutex);
                ++t->stats.submitted;
                if (t->waiting)
                {
                    ++t->stats.dropped;
                    t->spare = std::move(t->waiting);
                }
                t->waiting = std::move(frame);
            }
            t->wake.notify_one();
            clear_error();
            return Ok;
        }

        std::int32_t set_camera(std::int32_t task, std::int32_t camera)
        {
            auto t = find(task);
            if (!t) return fail(InvalidHandle, "not a task");
            if (t->options.mode != ModeLive) return fail(WrongMode, "only Live tasks can read a camera");
            if (camera < 0) return fail(InvalidArgument, "not a camera handle");
            if (camera > 0)
                if (Error e = camera_check(camera)) return fail(e.status, e.message);
            {
                std::lock_guard<std::mutex> lock(t->mutex);
                t->camera = camera;
                t->camera_frame = 0;
            }
            t->wake.notify_one();
            clear_error();
            return Ok;
        }

        std::int32_t get_camera(std::int32_t task)
        {
            auto t = find(task);
            if (!t) return 0;
            std::lock_guard<std::mutex> lock(t->mutex);
            return t->camera;
        }

        std::shared_ptr<const Result> result(std::int32_t handle)
        {
            std::lock_guard<std::mutex> lock(g_results_mutex);
            auto it = g_results.find(handle);
            return it == g_results.end() ? nullptr : it->second;
        }

        std::int32_t free_result(std::int32_t handle)
        {
            std::lock_guard<std::mutex> lock(g_results_mutex);
            auto it = g_results.find(handle);
            if (it == g_results.end()) return fail(InvalidHandle, "not a result, or it was replaced by newer ones");
            auto q = g_results_of.find(it->second->task);
            if (q != g_results_of.end())
                for (auto h = q->second.begin(); h != q->second.end(); ++h)
                    if (*h == handle)
                    {
                        q->second.erase(h);
                        break;
                    }
            g_results.erase(it);
            clear_error();
            return Ok;
        }
    }  // namespace core
}  // namespace mpx
