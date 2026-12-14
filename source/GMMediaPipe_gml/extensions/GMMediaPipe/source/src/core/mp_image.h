#pragma once
// Pixel format conversion: every format a game can hand over -> tightly packed RGB or RGBA
#include "mp_types.h"

namespace mpx
{
    // Bytes a picture takes; 0 when the size / format / stride is not valid.
    // stride 0 = no padding. Planar formats: stride is the Y plane's (and NV12 / NV21's chroma plane's), I420's chroma
    // planes use half of it.
    std::size_t image_bytes(int width, int height, int stride, std::int32_t format);
    // src must hold image_bytes() bytes. Reuses out's memory.
    void convert_image(const std::uint8_t* src, int width, int height, int stride, std::int32_t format, int channels, Image& out);

    // Two-plane NV12 as cameras give it. Pictures with a side over 1280 come out at half size: the models look at
    // 128 to 320 pixels, and the results are normalised.
    void convert_nv12(const std::uint8_t* y, int y_stride, const std::uint8_t* uv, int uv_stride, int width, int height,
                      bool full_range, bool bt709, int channels, Image& out);

    // MediaPipe has a rotation option of its own, but it is not used: in 0.10.33 the pose landmarker finds hardly anybody
    // in a picture that lies on its side, and the segmenter squeezes the upright mask into the size of the given picture.
    // So the picture is turned upright first (rotation: clockwise), and the results are turned back afterwards.
    void turn_upright(const Image& in, int rotation, Image& out);
    // The picture stretched by up to 3 pixels, so that both sides are multiples of 4. Tasks with masks need it: with other
    // sizes MediaPipe 0.10.33 reads its padded masks wrongly (Windows and macOS: the process aborts; browsers: the task
    // aborts; iOS: a wrong mask).
    void to_multiple_of_4(const Image& in, Image& out);
    // Landmarks, boxes, keypoints and masks back onto the picture as it was given. World landmarks and the head matrix
    // stay upright: they describe the body, not the picture.
    void turn_results_back(Result& result, int rotation);
    // The class number of each pixel, from the confidence masks: the class with the highest one. A model with a single
    // mask gives 1 where it is over 0.5. MediaPipe can make this mask too, but on the CPU it takes 0.9 s for 640 x 480
    // instead of 2 ms, and with the selfie model its numbers are the wrong way round.
    void make_category_mask(Result& result);
}  // namespace mpx
