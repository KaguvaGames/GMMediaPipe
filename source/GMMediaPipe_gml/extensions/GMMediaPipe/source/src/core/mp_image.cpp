#include "mp_image.h"
#include <cstddef>
#include <cstring>
#include <cmath>
#include <algorithm>

namespace mpx
{
    namespace
    {
        constexpr int kMaxSide = 16384;

        int min_stride(int width, std::int32_t format)
        {
            switch (format)
            {
            case Rgba8:
            case Bgra8: return width * 4;
            case Rgb8: return width * 3;
            case Yuy2: return ((width + 1) / 2) * 4;
            case Nv12:
            case Nv21:
            case I420: return ((width + 1) / 2) * 2;  // the chroma planes need an even width
            default: return width;
            }
        }

        inline std::uint8_t clamp8(int v) { return static_cast<std::uint8_t>(v < 0 ? 0 : (v > 255 ? 255 : v)); }

        // BT.601 limited range, the one cameras deliver
        inline void yuv(int y, int u, int v, std::uint8_t* d)
        {
            const int c = 298 * (y - 16), e = u - 128, f = v - 128;
            d[0] = clamp8((c + 409 * f + 128) >> 8);
            d[1] = clamp8((c - 100 * e - 208 * f + 128) >> 8);
            d[2] = clamp8((c + 516 * e + 128) >> 8);
        }
    }  // namespace

    std::size_t image_bytes(int width, int height, int stride, std::int32_t format)
    {
        if (width <= 0 || height <= 0 || width > kMaxSide || height > kMaxSide) return 0;
        if (format < 0 || format >= FormatCount) return 0;
        const int least = min_stride(width, format);
        if (stride == 0) stride = least;
        if (stride < least) return 0;
        const std::size_t s = static_cast<std::size_t>(stride), h = static_cast<std::size_t>(height), ch = (h + 1) / 2;
        switch (format)
        {
        case Nv12:
        case Nv21: return s * h + s * ch;
        case I420: return s * h + 2 * (s / 2) * ch;
        default: return s * (h - 1) + static_cast<std::size_t>(least);  // the last row needs no padding
        }
    }

    void convert_image(const std::uint8_t* src, int width, int height, int stride, std::int32_t format, int channels, Image& out)
    {
        if (stride == 0) stride = min_stride(width, format);
        out.width = width;
        out.height = height;
        out.channels = channels;
        out.pixels.resize(static_cast<std::size_t>(width) * height * channels);
        const std::size_t s = static_cast<std::size_t>(stride), h = static_cast<std::size_t>(height);
        for (int y = 0; y < height; ++y)
        {
            std::uint8_t* d = out.pixels.data() + static_cast<std::size_t>(y) * width * channels;
            const std::uint8_t* row = src + s * static_cast<std::size_t>(y);
            switch (format)
            {
            case Rgba8:
                for (int x = 0; x < width; ++x, d += channels, row += 4) { d[0] = row[0]; d[1] = row[1]; d[2] = row[2]; }
                break;
            case Bgra8:
                for (int x = 0; x < width; ++x, d += channels, row += 4) { d[0] = row[2]; d[1] = row[1]; d[2] = row[0]; }
                break;
            case Rgb8:
                for (int x = 0; x < width; ++x, d += channels, row += 3) { d[0] = row[0]; d[1] = row[1]; d[2] = row[2]; }
                break;
            case Gray8:
                for (int x = 0; x < width; ++x, d += channels, ++row) d[0] = d[1] = d[2] = row[0];
                break;
            case Yuy2:
                for (int x = 0; x < width; ++x, d += channels)
                {
                    const std::uint8_t* p = row + (x / 2) * 4;
                    yuv(p[(x & 1) * 2], p[1], p[3], d);
                }
                break;
            case Nv12:
            case Nv21:
            {
                const std::uint8_t* uv = src + s * h + s * static_cast<std::size_t>(y / 2);
                const int u = format == Nv12 ? 0 : 1;
                for (int x = 0; x < width; ++x, d += channels)
                {
                    const std::uint8_t* p = uv + (x / 2) * 2;
                    yuv(row[x], p[u], p[1 - u], d);
                }
                break;
            }
            case I420:
            {
                const std::size_t cs = s / 2;
                const std::uint8_t* pu = src + s * h + cs * static_cast<std::size_t>(y / 2);
                const std::uint8_t* pv = pu + cs * ((h + 1) / 2);
                for (int x = 0; x < width; ++x, d += channels) yuv(row[x], pu[x / 2], pv[x / 2], d);
                break;
            }
            default: break;
            }
            if (channels == 4)  // the game's alpha means nothing to MediaPipe: always opaque
            {
                std::uint8_t* a = out.pixels.data() + static_cast<std::size_t>(y) * width * 4 + 3;
                for (int x = 0; x < width; ++x, a += 4) *a = 255;
            }
        }
    }

    void convert_nv12(const std::uint8_t* y, int y_stride, const std::uint8_t* uv, int uv_stride, int width, int height,
                      bool full_range, bool bt709, int channels, Image& out)
    {
        const int step = width > 1280 || height > 1280 ? 2 : 1;
        const int w = width / step, h = height / step;
        out.width = w;
        out.height = h;
        out.channels = channels;
        out.pixels.resize(static_cast<std::size_t>(w) * h * channels);
        // 8.8 fixed point
        const int ky = full_range ? 256 : 298, oy = full_range ? 0 : 16;
        const int rv = full_range ? (bt709 ? 403 : 359) : (bt709 ? 459 : 409);
        const int gu = full_range ? (bt709 ? 48 : 88) : (bt709 ? 55 : 100);
        const int gv = full_range ? (bt709 ? 120 : 183) : (bt709 ? 136 : 208);
        const int bu = full_range ? (bt709 ? 475 : 454) : (bt709 ? 541 : 516);
        for (int j = 0; j < h; ++j)
        {
            const std::uint8_t* ry = y + static_cast<std::ptrdiff_t>(j) * step * y_stride;
            const std::uint8_t* rc = uv + static_cast<std::ptrdiff_t>(j * step / 2) * uv_stride;
            std::uint8_t* d = out.pixels.data() + static_cast<std::size_t>(j) * w * channels;
            for (int i = 0; i < w; ++i, d += channels)
            {
                const int x = i * step;
                const std::uint8_t* c = rc + (x / 2) * 2;
                const int l = ky * (ry[x] - oy) + 128, u = c[0] - 128, v = c[1] - 128;
                d[0] = clamp8((l + rv * v) >> 8);
                d[1] = clamp8((l - gu * u - gv * v) >> 8);
                d[2] = clamp8((l + bu * u) >> 8);
                if (channels == 4) d[3] = 255;
            }
        }
    }

    namespace
    {
        template <int C>
        void turn_pixels(const std::uint8_t* s, int w, int h, int rotation, std::uint8_t* out)
        {
            // where the first pixel goes, and the steps for one pixel right and one row down in the given picture
            const std::ptrdiff_t W = rotation == 180 ? w : h;  // the upright picture's width
            std::ptrdiff_t start, right, down;
            if (rotation == 90) { start = W - 1; right = W; down = -1; }
            else if (rotation == 180) { start = static_cast<std::ptrdiff_t>(w) * h - 1; right = -1; down = -W; }
            else { start = W * (w - 1); right = -W; down = 1; }
            for (int y = 0; y < h; ++y)
            {
                std::uint8_t* d = out + (start + down * y) * C;
                for (int x = 0; x < w; ++x, s += C, d += right * C) std::memcpy(d, s, C);
            }
        }

        // x, y (0..1) of the upright picture -> of the given one
        void point_back(float& x, float& y, int rotation)
        {
            const float ux = x, uy = y;
            if (rotation == 90) { x = uy; y = 1.0f - ux; }
            else if (rotation == 180) { x = 1.0f - ux; y = 1.0f - uy; }
            else { x = 1.0f - uy; y = ux; }
        }
    }  // namespace

    void to_multiple_of_4(const Image& in, Image& out)
    {
        out.width = (in.width + 3) & ~3;
        out.height = (in.height + 3) & ~3;
        out.channels = in.channels;
        const std::size_t c = static_cast<std::size_t>(in.channels);
        out.pixels.resize(static_cast<std::size_t>(out.width) * static_cast<std::size_t>(out.height) * c);
        std::uint8_t* d = out.pixels.data();
        for (int y = 0; y < out.height; ++y)
        {
            const std::uint8_t* row = in.pixels.data() + static_cast<std::size_t>(y * in.height / out.height) * static_cast<std::size_t>(in.width) * c;
            for (int x = 0; x < out.width; ++x, d += c) std::memcpy(d, row + static_cast<std::size_t>(x * in.width / out.width) * c, c);
        }
    }

    void turn_upright(const Image& in, int rotation, Image& out)
    {
        const bool side = rotation == 90 || rotation == 270;
        out.width = side ? in.height : in.width;
        out.height = side ? in.width : in.height;
        out.channels = in.channels;
        out.pixels.resize(in.pixels.size());
        if (in.channels == 4) turn_pixels<4>(in.pixels.data(), in.width, in.height, rotation, out.pixels.data());
        else turn_pixels<3>(in.pixels.data(), in.width, in.height, rotation, out.pixels.data());
    }

    void turn_results_back(Result& r, int rotation)
    {
        if (rotation == 0) return;
        for (Item& it : r.items)
        {
            for (std::size_t i = 0; i + 1 < it.landmarks.size(); i += kLandmarkFloats) point_back(it.landmarks[i], it.landmarks[i + 1], rotation);
            for (std::size_t i = 0; i + 1 < it.keypoints.size(); i += 2) point_back(it.keypoints[i], it.keypoints[i + 1], rotation);
            if (it.box.size() >= 4)
            {
                float x1 = it.box[0], y1 = it.box[1], x2 = x1 + it.box[2], y2 = y1 + it.box[3];
                point_back(x1, y1, rotation);
                point_back(x2, y2, rotation);
                it.box[0] = std::min(x1, x2);
                it.box[1] = std::min(y1, y2);
                it.box[2] = std::abs(x2 - x1);
                it.box[3] = std::abs(y2 - y1);
            }
        }
        if (r.masks.empty()) return;
        const int uw = r.mask_width, uh = r.mask_height;
        const bool side = rotation == 90 || rotation == 270;
        const int w = side ? uh : uw, h = side ? uw : uh;
        std::vector<float> upright;
        for (std::vector<float>& m : r.masks)
        {
            upright.swap(m);
            m.resize(upright.size());
            float* d = m.data();
            for (int y = 0; y < h; ++y)
                for (int x = 0; x < w; ++x, ++d)
                {
                    const int sx = rotation == 90 ? uw - 1 - y : rotation == 180 ? uw - 1 - x : y;
                    const int sy = rotation == 90 ? x : rotation == 180 ? uh - 1 - y : uh - 1 - x;
                    *d = upright[static_cast<std::size_t>(sy) * static_cast<std::size_t>(uw) + static_cast<std::size_t>(sx)];
                }
        }
        r.mask_width = w;
        r.mask_height = h;
    }

    void make_category_mask(Result& r)
    {
        if (r.masks.empty()) return;
        const std::size_t n = r.masks[0].size();
        r.category_mask.assign(n, 0);
        if (r.masks.size() == 1)
        {
            for (std::size_t i = 0; i < n; ++i) r.category_mask[i] = r.masks[0][i] > 0.5f ? 1 : 0;
            return;
        }
        std::vector<float> best = r.masks[0];
        for (std::size_t c = 1; c < r.masks.size() && c < 256; ++c)
        {
            const std::vector<float>& m = r.masks[c];
            for (std::size_t i = 0; i < n; ++i)
                if (m[i] > best[i])
                {
                    best[i] = m[i];
                    r.category_mask[i] = static_cast<std::uint8_t>(c);
                }
        }
    }
}  // namespace mpx
