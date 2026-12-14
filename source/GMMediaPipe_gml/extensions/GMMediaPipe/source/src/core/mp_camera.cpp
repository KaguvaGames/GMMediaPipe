#ifdef _WIN32
#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#ifndef NOMINMAX
#define NOMINMAX
#endif
#endif
#include "mp_camera.h"
#include "mp_image.h"

#include "../../third_party/gmcamera/gmcamera_frame.h"

#include <atomic>
#include <chrono>
#include <thread>

namespace mpx
{
    namespace
    {
        // Looked up again while it is missing: the game may start GMCamera later
        const GMCameraFrameAPI* api()
        {
            static std::atomic<const GMCameraFrameAPI*> found{ nullptr };
            const GMCameraFrameAPI* a = found.load();
            if (!a) found.store(a = gmcamera_find_frame_api());
            return a;
        }
    }  // namespace

    Error camera_check(std::int32_t camera)
    {
        const GMCameraFrameAPI* a = api();
        if (!a) return { CameraNotFound, "the GMCamera extension is not in this game" };
        GMCameraFrame f{};
        f.struct_size = sizeof(f);
        const std::int32_t r = a->acquire_latest(camera, 0, &f);
        if (r == GMCAMERA_OK) a->release(&f);
        if (r == GMCAMERA_INVALID_CAMERA) return { CameraNotFound, "camera " + std::to_string(camera) + " is not open" };
        return {};
    }

    std::int32_t camera_take(std::int32_t camera, std::uint64_t& last_id, int wait_ms, int channels, Frame& out)
    {
        const GMCameraFrameAPI* a = api();
        if (!a) return CameraNotFound;
        GMCameraFrame f{};
        f.struct_size = sizeof(f);
        const std::int32_t r = a->wait_frame(camera, last_id, wait_ms, &f);
        if (r == GMCAMERA_INVALID_CAMERA) return CameraNotFound;
        if (r != GMCAMERA_OK)
        {
            // TOO_MANY_HELD comes back at once: don't spin on it
            if (r != GMCAMERA_TIMEOUT) std::this_thread::sleep_for(std::chrono::milliseconds(5));
            return NoData;
        }
        last_id = f.id;
        if (f.format == GMCAMERA_FORMAT_NV12)
            convert_nv12(f.planes[0], f.strides[0], f.planes[1], f.strides[1], f.width, f.height, f.full_range != 0,
                         f.matrix == GMCAMERA_MATRIX_BT709, channels, out.image);
        else
            convert_image(f.planes[0], f.width, f.height, f.strides[0], Rgba8, channels, out.image);
        out.width = f.width;
        out.height = f.height;
        out.rotation = ((f.rotation % 360) + 360) % 360;
        out.mirrored = f.mirrored != 0;
        out.timestamp = static_cast<double>(f.timestamp_ns) / 1.0e6;
        a->release(&f);
        return Ok;
    }
}  // namespace mpx
