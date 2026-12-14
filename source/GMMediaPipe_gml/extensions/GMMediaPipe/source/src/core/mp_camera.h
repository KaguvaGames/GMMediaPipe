#pragma once
// Frames straight from the GMCamera extension, when the game has it (gmcamera_frame.h, GMCamera's docs/FRAME_HANDOFF.md)
#include "mp_types.h"

namespace mpx
{
    // A picture on its way to an engine
    struct Frame
    {
        Image image;           // can be smaller than the original
        int width = 0;         // size of the original picture
        int height = 0;
        int rotation = 0;
        bool mirrored = false;
        double timestamp = 0.0;
    };

    Error camera_check(std::int32_t camera);  // Ok when GMCamera is there and this camera is open
    // Waits up to wait_ms for a frame newer than last_id and converts it.
    // Ok, NoData (nothing new yet) or CameraNotFound (closed). Worker threads only.
    std::int32_t camera_take(std::int32_t camera, std::uint64_t& last_id, int wait_ms, int channels, Frame& out);
}  // namespace mpx
