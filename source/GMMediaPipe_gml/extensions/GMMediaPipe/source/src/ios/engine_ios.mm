// GMMediaPipe on iOS: the engine on Google's MediaPipeTasksVision (Objective-C). Its classes come from
// GMMediaPipeTasks.framework, which tools/mac/mp_ios_framework.sh links from Google's static libraries.
#import <CoreVideo/CoreVideo.h>
#import <Foundation/Foundation.h>
#import <MediaPipeTasksVision/MPPFaceDetector.h>
#import <MediaPipeTasksVision/MPPFaceLandmarker.h>
#import <MediaPipeTasksVision/MPPGestureRecognizer.h>
#import <MediaPipeTasksVision/MPPHandLandmarker.h>
#import <MediaPipeTasksVision/MPPImageSegmenter.h>
#import <MediaPipeTasksVision/MPPObjectDetector.h>
#import <MediaPipeTasksVision/MPPPoseLandmarker.h>

#include "core/mp_types.h"

#include <algorithm>

#if !__has_feature(objc_arc)
#error "engine_ios.mm needs -fobjc-arc"
#endif

namespace
{
    std::string text(NSString* s) { return s ? std::string(s.UTF8String) : std::string(); }
    NSString* text(const std::string& s) { return @(s.c_str()); }

    NSArray<NSString*>* names(const std::vector<std::string>& v)
    {
        NSMutableArray<NSString*>* a = [NSMutableArray array];
        for (const std::string& s : v) [a addObject:text(s)];
        return a;
    }

    template <typename L>
    std::vector<float> landmarks(NSArray<L*>* list)
    {
        std::vector<float> v;
        v.reserve(list.count * mpx::kLandmarkFloats);
        for (L* l in list) v.insert(v.end(), { l.x, l.y, l.z, l.visibility ? l.visibility.floatValue : 1.0f, l.presence ? l.presence.floatValue : 1.0f });
        return v;
    }

    std::vector<mpx::Category> categories(NSArray<MPPCategory*>* list)
    {
        std::vector<mpx::Category> v;
        for (MPPCategory* c in list) v.push_back({ static_cast<std::int32_t>(c.index), c.score, text(c.categoryName) });
        return v;
    }

    id at(NSArray* list, NSUInteger i) { return i < list.count ? list[i] : nil; }

    void copy_masks(NSArray<MPPMask*>* list, mpx::Result& out)
    {
        for (MPPMask* m in list)
        {
            out.mask_width = static_cast<int>(m.width);
            out.mask_height = static_cast<int>(m.height);
            const float* f = m.float32Data;
            out.masks.emplace_back(f, f + m.width * m.height);
        }
    }

    class IosEngine final : public mpx::Engine
    {
    public:
        ~IosEngine() override
        {
            @autoreleasepool
            {
                task_ = nil;
                if (path_) [NSFileManager.defaultManager removeItemAtPath:path_ error:nil];
                if (pixels_) CVPixelBufferRelease(pixels_);
            }
        }

        mpx::Error create(std::int32_t type, const mpx::ModelBytes& model, const mpx::Options& o) override
        {
            @autoreleasepool
            {
                type_ = type;
                live_ = o.mode == mpx::ModeLive;
                max_results_ = static_cast<std::size_t>(o.max_results);
                // This version of MediaPipe for iOS only takes files: the model goes into a temporary one until the end
                path_ = [NSTemporaryDirectory() stringByAppendingPathComponent:[NSString stringWithFormat:@"gmmediapipe_%@.task", NSUUID.UUID.UUIDString]];
                NSError* error = nil;
                NSData* data = [NSData dataWithBytesNoCopy:const_cast<std::uint8_t*>(model->data()) length:model->size() freeWhenDone:NO];
                if (![data writeToFile:path_ options:0 error:&error]) return failed(mpx::ModelInvalid, error, "writing the model to a temporary file");
                @try
                {
                    error = make(o);
                }
                @catch (NSException* e)
                {
                    return { mpx::ModelInvalid, text(e.reason) };
                }
                if (!task_) return failed(mpx::ModelInvalid, error, "loading the model");
                if (type == mpx::ImageSegmenter)
                    for (NSString* l in ((MPPImageSegmenter*)task_).labels) labels_.push_back(text(l));
                return {};
            }
        }

        mpx::Error run(const mpx::Image& image, std::int64_t time, mpx::Result& out) override
        {
            @autoreleasepool
            {
                NSError* error = nil;
                MPPImage* picture = wrap(image, &error);
                if (!picture) return failed(mpx::InferenceFailed, error, "reading the picture");
                @try
                {
                    return analyse(picture, static_cast<NSInteger>(time), static_cast<float>(image.width), static_cast<float>(image.height), out);
                }
                @catch (NSException* e)
                {
                    return { mpx::InferenceFailed, "the analysis failed: " + text(e.reason) };
                }
            }
        }

        std::vector<std::string> labels() override { return labels_; }

    private:
        static mpx::Error failed(mpx::Status status, NSError* e, const char* what)
        {
            return { status, std::string(what) + " failed" + (e ? ": " + text(e.localizedDescription) : std::string()) };
        }

        // Makes task_, or answers why not
        NSError* make(const mpx::Options& o)
        {
            NSError* error = nil;
            MPPBaseOptions* base = [[MPPBaseOptions alloc] init];
            base.modelAssetPath = path_;
            base.delegate = o.delegate == mpx::DelegateGpu ? MPPDelegateGPU : MPPDelegateCPU;
            const MPPRunningMode mode = live_ ? MPPRunningModeVideo : MPPRunningModeImage;
            switch (type_)
            {
            case mpx::HandLandmarker:
            {
                MPPHandLandmarkerOptions* x = [[MPPHandLandmarkerOptions alloc] init];
                x.baseOptions = base;
                x.runningMode = mode;
                x.numHands = o.max_results;
                x.minHandDetectionConfidence = o.min_detection;
                x.minHandPresenceConfidence = o.min_presence;
                x.minTrackingConfidence = o.min_tracking;
                task_ = [[MPPHandLandmarker alloc] initWithOptions:x error:&error];
                break;
            }
            case mpx::GestureRecognizer:
            {
                MPPGestureRecognizerOptions* x = [[MPPGestureRecognizerOptions alloc] init];
                x.baseOptions = base;
                x.runningMode = mode;
                x.numHands = o.max_results;
                x.minHandDetectionConfidence = o.min_detection;
                x.minHandPresenceConfidence = o.min_presence;
                x.minTrackingConfidence = o.min_tracking;
                if (!o.allow.empty() || !o.deny.empty())
                {
                    MPPClassifierOptions* c = [[MPPClassifierOptions alloc] init];
                    if (!o.allow.empty()) c.categoryAllowlist = names(o.allow);
                    if (!o.deny.empty()) c.categoryDenylist = names(o.deny);
                    x.cannedGesturesClassifierOptions = c;
                }
                task_ = [[MPPGestureRecognizer alloc] initWithOptions:x error:&error];
                break;
            }
            case mpx::PoseLandmarker:
            {
                MPPPoseLandmarkerOptions* x = [[MPPPoseLandmarkerOptions alloc] init];
                x.baseOptions = base;
                x.runningMode = mode;
                x.numPoses = o.max_results;
                x.minPoseDetectionConfidence = o.min_detection;
                x.minPosePresenceConfidence = o.min_presence;
                x.minTrackingConfidence = o.min_tracking;
                x.shouldOutputSegmentationMasks = o.pose_masks;
                task_ = [[MPPPoseLandmarker alloc] initWithOptions:x error:&error];
                break;
            }
            case mpx::FaceLandmarker:
            {
                MPPFaceLandmarkerOptions* x = [[MPPFaceLandmarkerOptions alloc] init];
                x.baseOptions = base;
                x.runningMode = mode;
                x.numFaces = o.max_results;
                x.minFaceDetectionConfidence = o.min_detection;
                x.minFacePresenceConfidence = o.min_presence;
                x.minTrackingConfidence = o.min_tracking;
                x.outputFaceBlendshapes = o.blendshapes;
                x.outputFacialTransformationMatrixes = o.transforms;
                task_ = [[MPPFaceLandmarker alloc] initWithOptions:x error:&error];
                break;
            }
            case mpx::FaceDetector:
            {
                MPPFaceDetectorOptions* x = [[MPPFaceDetectorOptions alloc] init];
                x.baseOptions = base;
                x.runningMode = mode;
                x.minDetectionConfidence = o.min_detection;
                x.minSuppressionThreshold = o.min_suppression;
                task_ = [[MPPFaceDetector alloc] initWithOptions:x error:&error];
                break;
            }
            case mpx::ObjectDetector:
            {
                MPPObjectDetectorOptions* x = [[MPPObjectDetectorOptions alloc] init];
                x.baseOptions = base;
                x.runningMode = mode;
                x.maxResults = o.max_results;
                x.scoreThreshold = o.min_detection;
                if (!o.allow.empty()) x.categoryAllowlist = names(o.allow);
                if (!o.deny.empty()) x.categoryDenylist = names(o.deny);
                task_ = [[MPPObjectDetector alloc] initWithOptions:x error:&error];
                break;
            }
            case mpx::ImageSegmenter:
            {
                MPPImageSegmenterOptions* x = [[MPPImageSegmenterOptions alloc] init];
                x.baseOptions = base;
                x.runningMode = mode;
                x.shouldOutputConfidenceMasks = YES;  // the core makes the category mask
                x.shouldOutputCategoryMask = NO;
                task_ = [[MPPImageSegmenter alloc] initWithOptions:x error:&error];
                break;
            }
            default: break;
            }
            return error;
        }

        // RGBA -> a BGRA pixel buffer (the format MediaPipe takes everywhere), reused while the size stays the same
        MPPImage* wrap(const mpx::Image& image, NSError** error)
        {
            const std::size_t w = static_cast<std::size_t>(image.width), h = static_cast<std::size_t>(image.height);
            if (pixels_ && (CVPixelBufferGetWidth(pixels_) != w || CVPixelBufferGetHeight(pixels_) != h))
            {
                CVPixelBufferRelease(pixels_);
                pixels_ = nullptr;
            }
            if (!pixels_)
            {
                NSDictionary* want = @{ (id)kCVPixelBufferIOSurfacePropertiesKey : @{} };
                if (CVPixelBufferCreate(kCFAllocatorDefault, w, h, kCVPixelFormatType_32BGRA, (__bridge CFDictionaryRef)want, &pixels_) != kCVReturnSuccess)
                    return nil;
            }
            CVPixelBufferLockBaseAddress(pixels_, 0);
            auto* base = static_cast<std::uint8_t*>(CVPixelBufferGetBaseAddress(pixels_));
            const std::size_t stride = CVPixelBufferGetBytesPerRow(pixels_);
            const std::uint8_t* s = image.pixels.data();
            for (std::size_t y = 0; y < h; ++y)
            {
                std::uint8_t* d = base + y * stride;
                for (std::size_t x = 0; x < w; ++x, s += 4, d += 4)
                {
                    d[0] = s[2];
                    d[1] = s[1];
                    d[2] = s[0];
                    d[3] = 255;
                }
            }
            CVPixelBufferUnlockBaseAddress(pixels_, 0);
            return [[MPPImage alloc] initWithPixelBuffer:pixels_ error:error];
        }

        mpx::Error analyse(MPPImage* image, NSInteger time, float width, float height, mpx::Result& out)
        {
            NSError* error = nil;
            switch (type_)
            {
            case mpx::HandLandmarker:
            {
                MPPHandLandmarker* t = task_;
                MPPHandLandmarkerResult* r = live_ ? [t detectVideoFrame:image timestampInMilliseconds:time error:&error] : [t detectImage:image error:&error];
                if (!r) return failed(mpx::InferenceFailed, error, "the analysis");
                copy_hands(r, out);
                return {};
            }
            case mpx::GestureRecognizer:
            {
                MPPGestureRecognizer* t = task_;
                MPPGestureRecognizerResult* r = live_ ? [t recognizeVideoFrame:image timestampInMilliseconds:time error:&error] : [t recognizeImage:image error:&error];
                if (!r) return failed(mpx::InferenceFailed, error, "the analysis");
                copy_hands(r, out);
                for (NSUInteger i = 0; i < out.items.size(); ++i) out.items[i].gestures = categories(at(r.gestures, i));
                return {};
            }
            case mpx::PoseLandmarker:
            {
                MPPPoseLandmarker* t = task_;
                MPPPoseLandmarkerResult* r = live_ ? [t detectVideoFrame:image timestampInMilliseconds:time error:&error] : [t detectImage:image error:&error];
                if (!r) return failed(mpx::InferenceFailed, error, "the analysis");
                out.items.resize(r.landmarks.count);
                for (NSUInteger i = 0; i < out.items.size(); ++i)
                {
                    out.items[i].landmarks = landmarks<MPPNormalizedLandmark>(r.landmarks[i]);
                    out.items[i].world = landmarks<MPPLandmark>(at(r.worldLandmarks, i));
                }
                copy_masks(r.segmentationMasks, out);
                return {};
            }
            case mpx::FaceLandmarker:
            {
                MPPFaceLandmarker* t = task_;
                MPPFaceLandmarkerResult* r = live_ ? [t detectVideoFrame:image timestampInMilliseconds:time error:&error] : [t detectImage:image error:&error];
                if (!r) return failed(mpx::InferenceFailed, error, "the analysis");
                out.items.resize(r.faceLandmarks.count);
                for (NSUInteger i = 0; i < out.items.size(); ++i)
                {
                    mpx::Item& it = out.items[i];
                    it.landmarks = landmarks<MPPNormalizedLandmark>(r.faceLandmarks[i]);
                    it.blendshapes = categories(static_cast<MPPClassifications*>(at(r.faceBlendshapes, i)).categories);
                    std::sort(it.blendshapes.begin(), it.blendshapes.end(), [](const mpx::Category& a, const mpx::Category& b) { return a.index < b.index; });
                    MPPTransformMatrix* m = at(r.facialTransformationMatrixes, i);
                    // column by column, as everywhere. (valueAtRow:column: reads it the other way round in 0.10.33)
                    if (m && m.rows == 4 && m.columns == 4) it.transform.assign(m.data, m.data + 16);
                }
                return {};
            }
            case mpx::FaceDetector:
            {
                MPPFaceDetector* t = task_;
                MPPFaceDetectorResult* r = live_ ? [t detectVideoFrame:image timestampInMilliseconds:time error:&error] : [t detectImage:image error:&error];
                if (!r) return failed(mpx::InferenceFailed, error, "the analysis");
                copy_detections(r.detections, width, height, out);
                if (out.items.size() > max_results_) out.items.resize(max_results_);  // MediaPipe has no limit here
                return {};
            }
            case mpx::ObjectDetector:
            {
                MPPObjectDetector* t = task_;
                MPPObjectDetectorResult* r = live_ ? [t detectVideoFrame:image timestampInMilliseconds:time error:&error] : [t detectImage:image error:&error];
                if (!r) return failed(mpx::InferenceFailed, error, "the analysis");
                copy_detections(r.detections, width, height, out);
                return {};
            }
            case mpx::ImageSegmenter:
            {
                MPPImageSegmenter* t = task_;
                MPPImageSegmenterResult* r = live_ ? [t segmentVideoFrame:image timestampInMilliseconds:time error:&error] : [t segmentImage:image error:&error];
                if (!r) return failed(mpx::InferenceFailed, error, "the analysis");
                copy_masks(r.confidenceMasks, out);
                return {};
            }
            default: return { mpx::InvalidArgument, "unknown task type" };
            }
        }

        template <typename R>
        static void copy_hands(R* r, mpx::Result& out)
        {
            out.items.resize(r.landmarks.count);
            for (NSUInteger i = 0; i < out.items.size(); ++i)
            {
                out.items[i].landmarks = landmarks<MPPNormalizedLandmark>(r.landmarks[i]);
                out.items[i].world = landmarks<MPPLandmark>(at(r.worldLandmarks, i));
                out.items[i].handedness = categories(at(r.handedness, i));
            }
        }

        static void copy_detections(NSArray<MPPDetection*>* list, float w, float h, mpx::Result& out)
        {
            for (MPPDetection* d in list)
            {
                mpx::Item it;
                it.objects = categories(d.categories);
                const CGRect b = d.boundingBox;
                it.box = { static_cast<float>(b.origin.x) / w, static_cast<float>(b.origin.y) / h, static_cast<float>(b.size.width) / w,
                           static_cast<float>(b.size.height) / h, it.objects.empty() ? 0.0f : it.objects[0].score };
                for (MPPNormalizedKeypoint* k in d.keypoints)
                {
                    it.keypoints.push_back(static_cast<float>(k.location.x));
                    it.keypoints.push_back(static_cast<float>(k.location.y));
                }
                out.items.push_back(std::move(it));
            }
        }

        std::int32_t type_ = 0;
        bool live_ = false;
        std::size_t max_results_ = 1;
        id task_ = nil;
        NSString* path_ = nil;
        CVPixelBufferRef pixels_ = nullptr;
        std::vector<std::string> labels_;
    };
}  // namespace

namespace mpx::platform
{
    Error availability()
    {
        // the framework is linked to the app: without it the app would not have started
        return {};
    }

    std::string library_version() { return "0.10.33"; }

    std::unique_ptr<Engine> make_engine() { return std::make_unique<IosEngine>(); }

    int image_channels() { return 4; }

    // Included files are in the app's bundle, in "games", with lower-case names
    bool read_file(const std::string& path, std::vector<std::uint8_t>& out)
    {
        @autoreleasepool
        {
            NSString* bundle = NSBundle.mainBundle.resourcePath;
            NSString* name = text(path);
            for (NSString* folder in @[ [bundle stringByAppendingPathComponent:@"games"], bundle ])
                for (NSString* n in @[ name, name.lowercaseString ])
                    if (read_whole_file(text([folder stringByAppendingPathComponent:n]), out)) return true;
            return false;
        }
    }
}  // namespace mpx::platform
