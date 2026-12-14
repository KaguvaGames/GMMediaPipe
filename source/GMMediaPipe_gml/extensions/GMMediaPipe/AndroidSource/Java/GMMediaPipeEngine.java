package com.gamemaker.mediapipe;

import android.app.ActivityManager;
import android.content.Context;
import android.content.res.AssetManager;
import android.graphics.RectF;
import android.os.Build;

import com.google.mediapipe.framework.image.ByteBufferExtractor;
import com.google.mediapipe.framework.image.ByteBufferImageBuilder;
import com.google.mediapipe.framework.image.MPImage;
import com.google.mediapipe.tasks.components.containers.Category;
import com.google.mediapipe.tasks.components.containers.Detection;
import com.google.mediapipe.tasks.components.containers.Landmark;
import com.google.mediapipe.tasks.components.containers.NormalizedKeypoint;
import com.google.mediapipe.tasks.components.containers.NormalizedLandmark;
import com.google.mediapipe.tasks.components.processors.ClassifierOptions;
import com.google.mediapipe.tasks.core.BaseOptions;
import com.google.mediapipe.tasks.core.Delegate;
import com.google.mediapipe.tasks.vision.core.BaseVisionTaskApi;
import com.google.mediapipe.tasks.vision.core.RunningMode;
import com.google.mediapipe.tasks.vision.facedetector.FaceDetector;
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarker;
import com.google.mediapipe.tasks.vision.facelandmarker.FaceLandmarkerResult;
import com.google.mediapipe.tasks.vision.gesturerecognizer.GestureRecognizer;
import com.google.mediapipe.tasks.vision.gesturerecognizer.GestureRecognizerResult;
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarker;
import com.google.mediapipe.tasks.vision.handlandmarker.HandLandmarkerResult;
import com.google.mediapipe.tasks.vision.imagesegmenter.ImageSegmenter;
import com.google.mediapipe.tasks.vision.imagesegmenter.ImageSegmenterResult;
import com.google.mediapipe.tasks.vision.objectdetector.ObjectDetector;
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarker;
import com.google.mediapipe.tasks.vision.poselandmarker.PoseLandmarkerResult;

import java.nio.ByteBuffer;
import java.nio.ByteOrder;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.Collections;
import java.util.List;
import java.util.Optional;

// One MediaPipe task for src/android/engine_android.cpp, which is the only user of this class (through JNI): a task is
// made, run and closed by C++, and a result comes back as one array of bytes (see Out).
public final class GMMediaPipeEngine {
    // The values of the GML enum MediaPipeTask
    private static final int HAND = 0, GESTURE = 1, POSE = 2, FACE = 3, FACE_BOX = 4, OBJECT = 5, SEGMENT = 6;

    private static Context context;

    private final int type;
    private final boolean live;
    private final int maxResults;
    private final BaseVisionTaskApi task;

    private static native void nativeAttach(AssetManager assets);

    public static void attach(Context c) {
        if (c == null) return;
        System.loadLibrary("GMMediaPipe");
        context = c.getApplicationContext();
        nativeAttach(context.getAssets());
    }

    // "" = tasks can run here
    static String available() {
        return Build.VERSION.SDK_INT >= 24 ? "" : "MediaPipe needs Android 7.0 (API 24)";
    }

    // MediaPipe makes the segmenter's masks with a compute shader, with the CPU delegate too: that is OpenGL ES 3.1. (The pose's
    // masks don't need it.) Found on an emulator with 3.0, where it fails with "glCreateShader ... GL_INVALID_ENUM"
    private static void requireSegmenter() {
        ActivityManager manager = (ActivityManager) context.getSystemService(Context.ACTIVITY_SERVICE);
        if (manager == null) return;
        int version = manager.getDeviceConfigurationInfo().reqGlEsVersion;
        if (version < 0x30001)
            throw new UnsupportedOperationException("the image segmenter needs OpenGL ES 3.1, this device has " + (version >> 16) + "." + (version & 0xffff));
    }

    // ints: mode, delegate, max_results, blendshapes, transforms, pose_masks. floats: detection, presence, tracking, suppression
    GMMediaPipeEngine(int type, ByteBuffer model, int[] ints, float[] floats, String[] allow, String[] deny) {
        this.type = type;
        live = ints[0] == 1;
        maxResults = ints[2];
        if (context == null) throw new IllegalStateException("the extension has no context yet");
        BaseOptions base = BaseOptions.builder().setModelAssetBuffer(model).setDelegate(ints[1] == 1 ? Delegate.GPU : Delegate.CPU).build();
        RunningMode mode = live ? RunningMode.VIDEO : RunningMode.IMAGE;
        switch (type) {
            case HAND:
                task = HandLandmarker.createFromOptions(context, HandLandmarker.HandLandmarkerOptions.builder().setBaseOptions(base).setRunningMode(mode)
                        .setNumHands(ints[2]).setMinHandDetectionConfidence(floats[0]).setMinHandPresenceConfidence(floats[1])
                        .setMinTrackingConfidence(floats[2]).build());
                break;
            case GESTURE: {
                ClassifierOptions.Builder names = ClassifierOptions.builder();
                if (allow.length > 0) names.setCategoryAllowlist(Arrays.asList(allow));
                if (deny.length > 0) names.setCategoryDenylist(Arrays.asList(deny));
                task = GestureRecognizer.createFromOptions(context, GestureRecognizer.GestureRecognizerOptions.builder().setBaseOptions(base).setRunningMode(mode)
                        .setNumHands(ints[2]).setMinHandDetectionConfidence(floats[0]).setMinHandPresenceConfidence(floats[1])
                        .setMinTrackingConfidence(floats[2]).setCannedGesturesClassifierOptions(names.build()).build());
                break;
            }
            case POSE:
                task = PoseLandmarker.createFromOptions(context, PoseLandmarker.PoseLandmarkerOptions.builder().setBaseOptions(base).setRunningMode(mode)
                        .setNumPoses(ints[2]).setMinPoseDetectionConfidence(floats[0]).setMinPosePresenceConfidence(floats[1])
                        .setMinTrackingConfidence(floats[2]).setOutputSegmentationMasks(ints[5] != 0).build());
                break;
            case FACE:
                task = FaceLandmarker.createFromOptions(context, FaceLandmarker.FaceLandmarkerOptions.builder().setBaseOptions(base).setRunningMode(mode)
                        .setNumFaces(ints[2]).setMinFaceDetectionConfidence(floats[0]).setMinFacePresenceConfidence(floats[1])
                        .setMinTrackingConfidence(floats[2]).setOutputFaceBlendshapes(ints[3] != 0)
                        .setOutputFacialTransformationMatrixes(ints[4] != 0).build());
                break;
            case FACE_BOX:
                task = FaceDetector.createFromOptions(context, FaceDetector.FaceDetectorOptions.builder().setBaseOptions(base).setRunningMode(mode)
                        .setMinDetectionConfidence(floats[0]).setMinSuppressionThreshold(floats[3]).build());
                break;
            case OBJECT: {
                ObjectDetector.ObjectDetectorOptions.Builder b = ObjectDetector.ObjectDetectorOptions.builder().setBaseOptions(base).setRunningMode(mode)
                        .setMaxResults(ints[2]).setScoreThreshold(floats[0]);
                if (allow.length > 0) b.setCategoryAllowlist(Arrays.asList(allow));
                if (deny.length > 0) b.setCategoryDenylist(Arrays.asList(deny));
                task = ObjectDetector.createFromOptions(context, b.build());
                break;
            }
            case SEGMENT:
                requireSegmenter();
                // the category mask is made in C++ from the confidence masks, as on the other platforms
                task = ImageSegmenter.createFromOptions(context, ImageSegmenter.ImageSegmenterOptions.builder().setBaseOptions(base).setRunningMode(mode)
                        .setOutputConfidenceMasks(true).setOutputCategoryMask(false).build());
                break;
            default:
                throw new IllegalArgumentException("unknown task type " + type);
        }
    }

    String[] labels() {
        return type == SEGMENT ? ((ImageSegmenter) task).getLabels().toArray(new String[0]) : new String[0];
    }

    void close() {
        task.close();
    }

    // rgba: the upright picture without row padding, a direct buffer that stays valid during the call
    byte[] run(ByteBuffer rgba, int width, int height, long time) {
        Out out = new Out();
        try (MPImage image = new ByteBufferImageBuilder(rgba, width, height, MPImage.IMAGE_FORMAT_RGBA).build()) {
            switch (type) {
                case HAND: {
                    HandLandmarker t = (HandLandmarker) task;
                    HandLandmarkerResult r = live ? t.detectForVideo(image, time) : t.detect(image);
                    hands(out, r.landmarks(), r.worldLandmarks(), r.handedness(), null);
                    out.i32(0);
                    break;
                }
                case GESTURE: {
                    GestureRecognizer t = (GestureRecognizer) task;
                    GestureRecognizerResult r = live ? t.recognizeForVideo(image, time) : t.recognize(image);
                    hands(out, r.landmarks(), r.worldLandmarks(), r.handedness(), r.gestures());
                    out.i32(0);
                    break;
                }
                case POSE: {
                    PoseLandmarker t = (PoseLandmarker) task;
                    PoseLandmarkerResult r = live ? t.detectForVideo(image, time) : t.detect(image);
                    hands(out, r.landmarks(), r.worldLandmarks(), null, null);
                    masks(out, r.segmentationMasks());
                    break;
                }
                case FACE: {
                    FaceLandmarker t = (FaceLandmarker) task;
                    FaceLandmarkerResult r = live ? t.detectForVideo(image, time) : t.detect(image);
                    List<List<NormalizedLandmark>> faces = r.faceLandmarks();
                    out.i32(faces.size());
                    for (int i = 0; i < faces.size(); i++) {
                        final int n = i;
                        out.item(faces.get(i), null, r.facialTransformationMatrixes().filter(m -> n < m.size()).map(m -> m.get(n)).orElse(null), null, null,
                                null, null, null, r.faceBlendshapes().filter(b -> n < b.size()).map(b -> b.get(n)).orElse(null));
                    }
                    out.i32(0);
                    break;
                }
                case FACE_BOX: {
                    FaceDetector t = (FaceDetector) task;
                    detections(out, (live ? t.detectForVideo(image, time) : t.detect(image)).detections(), width, height);
                    break;
                }
                case OBJECT: {
                    ObjectDetector t = (ObjectDetector) task;
                    detections(out, (live ? t.detectForVideo(image, time) : t.detect(image)).detections(), width, height);
                    break;
                }
                default: {
                    ImageSegmenter t = (ImageSegmenter) task;
                    ImageSegmenterResult r = live ? t.segmentForVideo(image, time) : t.segment(image);
                    out.i32(0);
                    masks(out, r.confidenceMasks());
                    break;
                }
            }
        }
        return out.bytes();
    }

    private static <T> T at(List<T> list, int i) {
        return list != null && i < list.size() ? list.get(i) : null;
    }

    private static void hands(Out out, List<List<NormalizedLandmark>> points, List<List<Landmark>> world, List<List<Category>> handedness,
                              List<List<Category>> gestures) {
        out.i32(points.size());
        for (int i = 0; i < points.size(); i++)
            out.item(points.get(i), at(world, i), null, null, null, at(handedness, i), at(gestures, i), null, null);
    }

    private void detections(Out out, List<Detection> found, float width, float height) {
        int n = type == FACE_BOX ? Math.min(found.size(), maxResults) : found.size();  // the face detector has no limit of its own
        out.i32(n);
        for (int i = 0; i < n; i++) {
            Detection d = found.get(i);
            RectF b = d.boundingBox();
            float score = d.categories().isEmpty() ? 0 : d.categories().get(0).score();
            float[] box = {b.left / width, b.top / height, b.width() / width, b.height() / height, score};
            List<NormalizedKeypoint> k = d.keypoints().orElse(Collections.emptyList());
            float[] keypoints = new float[k.size() * 2];
            for (int j = 0; j < k.size(); j++) {
                keypoints[j * 2] = k.get(j).x();
                keypoints[j * 2 + 1] = k.get(j).y();
            }
            out.item(null, null, null, box, keypoints, null, null, d.categories(), null);
        }
        out.i32(0);
    }

    private static void masks(Out out, Optional<List<MPImage>> given) {
        List<MPImage> list = given.orElse(new ArrayList<>());
        out.i32(list.size());
        for (MPImage m : list) {
            ByteBuffer pixels = ByteBufferExtractor.extract(m, MPImage.IMAGE_FORMAT_VEC32F1);
            pixels.rewind();
            out.i32(m.getWidth());
            out.i32(m.getHeight());
            out.raw(pixels, m.getWidth() * m.getHeight() * 4);
            m.close();
        }
    }

    // The answer to C++, little-endian: i32 count, items; i32 count, masks (i32 width, i32 height, floats).
    // An item: landmarks, world, transform, box, keypoints (i32 count, floats), then handedness, gestures, objects,
    // blendshapes (i32 count, then i32 index, f32 score, i32 length, UTF-8 name).
    private static final class Out {
        private ByteBuffer b = ByteBuffer.allocate(16384).order(ByteOrder.LITTLE_ENDIAN);

        private void room(int n) {
            if (b.remaining() >= n) return;
            ByteBuffer bigger = ByteBuffer.allocate(Math.max(b.capacity() * 2, b.position() + n)).order(ByteOrder.LITTLE_ENDIAN);
            b.flip();
            bigger.put(b);
            b = bigger;
        }

        void i32(int v) {
            room(4);
            b.putInt(v);
        }

        void raw(ByteBuffer from, int n) {
            room(n);
            ByteBuffer part = from.duplicate();
            part.limit(n);
            b.put(part);
        }

        void floats(float[] v) {
            i32(v == null ? 0 : v.length);
            if (v == null) return;
            room(v.length * 4);
            for (float f : v) b.putFloat(f);
        }

        void point(float x, float y, float z, Optional<Float> visibility, Optional<Float> presence) {
            b.putFloat(x).putFloat(y).putFloat(z).putFloat(visibility.orElse(1f)).putFloat(presence.orElse(1f));
        }

        void categories(List<Category> list) {
            i32(list == null ? 0 : list.size());
            if (list == null) return;
            for (Category c : list) {
                byte[] name = (c.categoryName() == null ? "" : c.categoryName()).getBytes(StandardCharsets.UTF_8);
                room(12 + name.length);
                b.putInt(c.index()).putFloat(c.score()).putInt(name.length).put(name);
            }
        }

        void item(List<NormalizedLandmark> points, List<Landmark> world, float[] transform, float[] box, float[] keypoints, List<Category> handedness,
                  List<Category> gestures, List<Category> objects, List<Category> blendshapes) {
            i32(points == null ? 0 : points.size() * 5);
            if (points != null) {
                room(points.size() * 20);
                for (NormalizedLandmark p : points) point(p.x(), p.y(), p.z(), p.visibility(), p.presence());
            }
            i32(world == null ? 0 : world.size() * 5);
            if (world != null) {
                room(world.size() * 20);
                for (Landmark p : world) point(p.x(), p.y(), p.z(), p.visibility(), p.presence());
            }
            floats(transform);
            floats(box);
            floats(keypoints);
            categories(handedness);
            categories(gestures);
            categories(objects);
            categories(blendshapes);
        }

        byte[] bytes() {
            return Arrays.copyOf(b.array(), b.position());
        }
    }
}
