// Runs the extension's C++ core and its iOS engine in the iOS simulator as a plain program, without GameMaker
// (the iOS 27 simulator refuses GameMaker 2024.14 apps). See run.sh.   main <models folder> <pictures folder>
#import <CoreGraphics/CoreGraphics.h>
#import <ImageIO/ImageIO.h>
#import <Foundation/Foundation.h>

#include "core/mp_core.h"
#include "core/mp_image.h"

#include <atomic>
#include <cmath>
#include <cstdio>
#include <mutex>
#include <thread>

using namespace mpx;

static int g_passed = 0, g_failed = 0;
static std::string g_models, g_pictures;

static bool check(const char* name, bool ok, const std::string& more = "")
{
    (ok ? g_passed : g_failed)++;
    printf("%s %s%s%s\n", ok ? "PASS" : "FAIL", name, more.empty() ? "" : ": ", more.c_str());
    return ok;
}

// A PNG as RGBA, turned counter-clockwise by angle, scaled to this width
static Image picture(const char* name, int width, int angle)
{
    NSURL* url = [NSURL fileURLWithPath:[NSString stringWithFormat:@"%s/%s", g_pictures.c_str(), name]];
    CGImageSourceRef s = CGImageSourceCreateWithURL((__bridge CFURLRef)url, nullptr);
    CGImageRef i = s ? CGImageSourceCreateImageAtIndex(s, 0, nullptr) : nullptr;
    Image out;
    if (!i) return out;
    out.width = width;
    out.height = static_cast<int>(width * CGImageGetHeight(i) / CGImageGetWidth(i));
    out.channels = 4;
    out.pixels.resize(static_cast<std::size_t>(out.width) * out.height * 4);
    CGColorSpaceRef c = CGColorSpaceCreateDeviceRGB();
    CGContextRef g = CGBitmapContextCreate(out.pixels.data(), out.width, out.height, 8, out.width * 4, c, kCGImageAlphaPremultipliedLast);
    CGContextDrawImage(g, CGRectMake(0, 0, out.width, out.height), i);
    CGContextRelease(g);
    CGColorSpaceRelease(c);
    CGImageRelease(i);
    CFRelease(s);
    if (angle == 0) return out;
    Image turned;
    turn_upright(out, 360 - angle, turned);
    return turned;
}

static PixelSource source(const Image& i, int rotation)
{
    PixelSource s;
    s.data = i.pixels.data();
    s.size = i.pixels.size();
    s.width = i.width;
    s.height = i.height;
    s.stride = 0;
    s.format = Rgba8;
    s.rotation = rotation;
    return s;
}

static std::int32_t load(std::int32_t type, const char* file, const Options& o, Error* error = nullptr)
{
    std::atomic<bool> done{ false };
    Error e;
    double ms = 0.0;
    const std::int32_t t = core::create(type, g_models + "/" + file, nullptr, o, [&](const ReadyInfo& i) { e = i.error; ms = i.load_ms; done = true; });
    if (t <= 0) e = { t, core::last_error() };
    else while (!done) std::this_thread::sleep_for(std::chrono::milliseconds(5));
    if (error) *error = e;
    else check((std::string("load ") + file).c_str(), !e, e.message + " " + std::to_string(static_cast<int>(ms)) + " ms");
    return t;
}

static std::shared_ptr<const Result> detect(std::int32_t task, const Image& i, int rotation = 0)
{
    const std::int32_t r = core::detect(task, source(i, rotation));
    if (r <= 0) printf("     detect: %d %s\n", r, core::last_error().c_str());
    auto p = core::result(r);
    return p ? p : std::make_shared<const Result>();
}

static float mask_at(const Result& r, float x, float y)
{
    if (r.masks.empty()) return -1.0f;
    const int px = std::min(r.mask_width - 1, std::max(0, static_cast<int>(x * r.mask_width))), py = std::min(r.mask_height - 1, std::max(0, static_cast<int>(y * r.mask_height)));
    return r.masks.back()[static_cast<std::size_t>(py) * r.mask_width + px];
}

int main(int argc, char** argv)
{
    @autoreleasepool
    {
        if (argc < 3) return 2;
        g_models = argv[1];
        g_pictures = argv[2];
        const Image thumb = picture("spr_mp_thumb.png", 640, 0), yoga = picture("spr_mp_yoga.png", 426, 0), dogs = picture("spr_mp_dogs.png", 960, 0);
        check("pictures", thumb.width == 640 && yoga.width == 426 && dogs.width == 960);

        Options o;
        std::int32_t hand = load(HandLandmarker, "hand_landmarker.task", o);
        auto base = detect(hand, thumb);
        if (check("one hand", base->items.size() == 1))
        {
            const Item& h = base->items[0];
            check("21 landmarks", h.landmarks.size() == 105 && h.world.size() == 105);
            check("right hand", !h.handedness.empty() && h.handedness[0].name == "Right", h.handedness.empty() ? "" : h.handedness[0].name);
            check("thumb up: tip above the wrist", h.landmarks[4 * 5 + 1] < h.landmarks[1]);
            for (int a = 90; a < 360; a += 90)
            {
                auto r = detect(hand, picture("spr_mp_thumb.png", 640, a), a);
                if (!check(("hand, rotation " + std::to_string(a)).c_str(), r->items.size() == 1)) continue;
                float x = r->items[0].landmarks[20], y = r->items[0].landmarks[21], ux = a == 90 ? 1 - y : a == 180 ? 1 - x : y, uy = a == 90 ? x : a == 180 ? 1 - y : 1 - x;
                check("  on the same place", std::hypot(ux - h.landmarks[20], uy - h.landmarks[21]) < 0.06f, std::to_string(ux) + "," + std::to_string(uy));
            }
        }
        std::int32_t gesture = load(GestureRecognizer, "gesture_recognizer.task", o);
        auto g = detect(gesture, thumb);
        check("Thumb_Up", g->items.size() == 1 && !g->items[0].gestures.empty() && g->items[0].gestures[0].name == "Thumb_Up");

        o.pose_masks = true;
        std::int32_t pose = load(PoseLandmarker, "pose_landmarker_lite.task", o);
        for (int w : { 300, 425, 426, 480 })
            for (int a = 0; a < 360; a += 90)
            {
                auto r = detect(pose, picture("spr_mp_yoga.png", w, a), a);
                const std::string name = "body, " + std::to_string(w) + " wide, rotation " + std::to_string(a);
                if (!check(name.c_str(), r->items.size() == 1 && r->items[0].landmarks.size() == 165 && r->items[0].world.size() == 165)) continue;
                const std::vector<float>& l = r->items[0].landmarks;
                const float m = std::max(mask_at(*r, l[23 * 5], l[23 * 5 + 1]), mask_at(*r, l[24 * 5], l[24 * 5 + 1]));
                check("  mask on the hips", m > 0.5f, std::to_string(m) + " " + std::to_string(r->mask_width) + "x" + std::to_string(r->mask_height));
            }

        o = {};
        o.blendshapes = o.transforms = true;
        std::int32_t face = load(FaceLandmarker, "face_landmarker.task", o);
        auto f = detect(face, thumb);
        if (check("one face", f->items.size() == 1))
        {
            const Item& i = f->items[0];
            check("478 landmarks, 52 blendshapes", i.landmarks.size() == 478 * 5 && i.blendshapes.size() == 52);
            check("head matrix: 30 to 80 cm away", i.transform.size() == 16 && i.transform[14] < -25.0f && i.transform[14] > -90.0f && i.transform[15] == 1.0f,
                  i.transform.size() == 16 ? std::to_string(i.transform[14]) : "");
        }
        std::int32_t box = load(FaceDetector, "blaze_face_short_range.tflite", Options{});
        auto b = detect(box, thumb);
        check("face box, 6 keypoints", b->items.size() == 1 && b->items[0].box.size() == 5 && b->items[0].keypoints.size() == 12);

        o = {};
        o.max_results = 5;
        o.min_detection = 0.3f;
        o.allow = { "dog" };
        std::int32_t object = load(ObjectDetector, "efficientdet_lite2_int8.tflite", o);
        auto d = detect(object, dogs);
        check("two dogs", d->items.size() == 2 && d->items[0].objects[0].name == "dog", std::to_string(d->items.size()));

        o = {};
        o.category_mask = true;
        std::int32_t segment = load(ImageSegmenter, "selfie_segmenter.tflite", o);
        for (int a = 0; a < 360; a += 90)
        {
            auto s = detect(segment, picture("spr_mp_thumb.png", 638, a), a);
            auto q = detect(box, picture("spr_mp_thumb.png", 638, a), a);
            if (!check("segment", s->masks.size() == 1 && !s->category_mask.empty() && q->items.size() == 1)) continue;
            const std::vector<float>& v = q->items[0].box;
            check("  mask on the face", mask_at(*s, v[0] + v[2] / 2, v[1] + v[3] / 2) > 0.7f);
        }

        o = {};
        o.mode = ModeLive;
        std::int32_t live = load(GestureRecognizer, "gesture_recognizer.task", o);
        std::atomic<int> good{ 0 }, all{ 0 };
        double total = 0.0;
        core::set_listener(live, [&](const FrameInfo& i) {
            if (!i.error && i.result && i.result->items.size() == 1) ++good;
            total += i.inference_ms;
            ++all;
        });
        for (int i = 0; i < 20; ++i)
        {
            core::submit(live, source(thumb, 0), i * 33.0);
            while (all <= i) std::this_thread::sleep_for(std::chrono::milliseconds(1));
        }
        check("20 live frames", good == 20, std::to_string(total / 20) + " ms each");

        Error e;
        load(HandLandmarker, "selfie_segmenter.tflite", Options{}, &e);
        check("a model of another task is refused", e.status == ModelInvalid, e.message);
        load(HandLandmarker, "nothing.task", Options{}, &e);
        check("a missing model is refused", e.status == ModelNotFound, e.message);
        core::destroy_all();
        check("all destroyed", !core::is_valid(hand) && core::result(1) == nullptr);
        printf("RESULT=%s passed=%d failed=%d\n", g_failed == 0 ? "PASS" : "FAIL", g_passed, g_failed);
        return g_failed == 0 ? 0 : 1;
    }
}
