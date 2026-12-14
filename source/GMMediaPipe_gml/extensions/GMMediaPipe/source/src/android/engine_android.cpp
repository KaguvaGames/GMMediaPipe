// GMMediaPipe on Android: the engine is AndroidSource/Java/GMMediaPipeEngine.java (Google's tasks-vision library has only
// a Java interface). This file calls it through JNI from whatever thread the core uses, and reads included files.
#include "core/mp_types.h"

#include <android/asset_manager.h>
#include <android/asset_manager_jni.h>
#include <jni.h>

#include <algorithm>
#include <cstring>

namespace
{
    // Filled once by GMMediaPipeEngine.attach() on the game's thread: FindClass on a thread of ours would look in
    // Android's own class loader, which does not know the app's classes.
    struct Java
    {
        JavaVM* vm = nullptr;
        AAssetManager* assets = nullptr;
        jobject assets_ref = nullptr;  // keeps the asset manager alive
        jclass engine = nullptr;
        jclass string = nullptr;
        jmethodID available = nullptr, create = nullptr, run = nullptr, labels = nullptr, close = nullptr, to_string = nullptr;
        bool ok = false;
    };
    Java g_java;

    // This thread's JNIEnv. A thread that had to be attached is detached at the end of the block
    class Env
    {
    public:
        Env()
        {
            if (!g_java.vm) return;
            if (g_java.vm->GetEnv(reinterpret_cast<void**>(&env_), JNI_VERSION_1_6) == JNI_EDETACHED)
                attached_ = g_java.vm->AttachCurrentThread(&env_, nullptr) == JNI_OK;
            if (env_) framed_ = env_->PushLocalFrame(64) == 0;
        }
        ~Env()
        {
            if (env_ && framed_) env_->PopLocalFrame(nullptr);
            if (attached_) g_java.vm->DetachCurrentThread();
        }
        Env(const Env&) = delete;
        Env& operator=(const Env&) = delete;
        JNIEnv* operator->() const { return env_; }
        JNIEnv* get() const { return env_; }

    private:
        JNIEnv* env_ = nullptr;
        bool attached_ = false;
        bool framed_ = false;
    };

    std::string text(JNIEnv* env, jstring s)
    {
        if (!s) return {};
        const char* c = env->GetStringUTFChars(s, nullptr);
        std::string out = c ? c : "";
        if (c) env->ReleaseStringUTFChars(s, c);
        return out;
    }

    // The exception in flight as a message ("" when there is none)
    std::string thrown(JNIEnv* env)
    {
        jthrowable t = env->ExceptionOccurred();
        if (!t) return {};
        env->ExceptionClear();
        std::string s = text(env, static_cast<jstring>(env->CallObjectMethod(t, g_java.to_string)));
        if (env->ExceptionCheck()) env->ExceptionClear();
        return s.empty() ? "unknown Java error" : s;
    }

    jobjectArray strings(JNIEnv* env, const std::vector<std::string>& v)
    {
        jobjectArray a = env->NewObjectArray(static_cast<jsize>(v.size()), g_java.string, nullptr);
        for (std::size_t i = 0; a && i < v.size(); ++i)
        {
            jstring s = env->NewStringUTF(v[i].c_str());
            env->SetObjectArrayElement(a, static_cast<jsize>(i), s);
            env->DeleteLocalRef(s);
        }
        return a;
    }

    // Reads what GMMediaPipeEngine.Out wrote. Past the end everything reads as 0 and ok() is false
    class In
    {
    public:
        explicit In(const std::vector<std::uint8_t>& b) : p_(b.data()), n_(b.size()) {}
        bool ok() const { return ok_; }
        std::int32_t i32()
        {
            std::int32_t v = 0;
            take(&v, 4);
            return v;
        }
        float f32()
        {
            float v = 0.0f;
            take(&v, 4);
            return v;
        }
        // A count of things of `size` bytes or more each
        std::size_t count(std::size_t size)
        {
            const std::int32_t n = i32();
            if (n < 0 || static_cast<std::size_t>(n) > n_ / size) ok_ = false;
            return ok_ ? static_cast<std::size_t>(n) : 0;
        }
        std::vector<float> floats(std::size_t n)
        {
            std::vector<float> v;
            if (n > n_ / 4) ok_ = false;
            if (!ok_) return v;
            v.resize(n);
            if (n > 0) take(v.data(), n * 4);
            return v;
        }
        std::vector<mpx::Category> categories()
        {
            std::vector<mpx::Category> v(count(12));
            for (mpx::Category& c : v)
            {
                c.index = i32();
                c.score = f32();
                c.name.resize(count(1));
                if (!c.name.empty()) take(c.name.data(), c.name.size());
            }
            return v;
        }

    private:
        void take(void* to, std::size_t n)
        {
            if (n > n_) ok_ = false;
            if (!ok_) return;
            std::memcpy(to, p_, n);
            p_ += n;
            n_ -= n;
        }
        const std::uint8_t* p_;
        std::size_t n_;
        bool ok_ = true;
    };

    class AndroidEngine final : public mpx::Engine
    {
    public:
        ~AndroidEngine() override
        {
            if (!object_) return;
            Env env;
            if (!env.get()) return;
            env->CallVoidMethod(object_, g_java.close);
            if (env->ExceptionCheck()) env->ExceptionClear();
            env->DeleteGlobalRef(object_);
        }

        mpx::Error create(std::int32_t type, const mpx::ModelBytes& model, const mpx::Options& o) override
        {
            Env env;
            if (!env.get()) return { mpx::NotSupported, "no Java environment" };
            model_ = model;  // MediaPipe reads the model from our memory
            jobject bytes = env->NewDirectByteBuffer(const_cast<std::uint8_t*>(model->data()), static_cast<jlong>(model->size()));
            const jint i[6] = { o.mode, o.delegate, o.max_results, o.blendshapes, o.transforms, o.pose_masks };
            const jfloat f[4] = { o.min_detection, o.min_presence, o.min_tracking, o.min_suppression };
            jintArray ints = env->NewIntArray(6);
            jfloatArray floats = env->NewFloatArray(4);
            if (bytes && ints && floats)
            {
                env->SetIntArrayRegion(ints, 0, 6, i);
                env->SetFloatArrayRegion(floats, 0, 4, f);
                jobject e = env->NewObject(g_java.engine, g_java.create, type, bytes, ints, floats, strings(env.get(), o.allow), strings(env.get(), o.deny));
                if (e && !env->ExceptionCheck()) object_ = env->NewGlobalRef(e);
            }
            const std::string why = thrown(env.get());
            const std::string unsupported = "java.lang.UnsupportedOperationException: ";  // GMMediaPipeEngine.requireSegmenter
            if (why.compare(0, unsupported.size(), unsupported) == 0) return { mpx::NotSupported, why.substr(unsupported.size()) };
            if (!why.empty() || !object_) return { mpx::ModelInvalid, why.empty() ? "out of memory" : why };
            jobjectArray names = static_cast<jobjectArray>(env->CallObjectMethod(object_, g_java.labels));
            if (thrown(env.get()).empty() && names)
                for (jsize n = env->GetArrayLength(names), k = 0; k < n; ++k)
                {
                    jstring s = static_cast<jstring>(env->GetObjectArrayElement(names, k));
                    labels_.push_back(text(env.get(), s));
                    env->DeleteLocalRef(s);
                }
            return {};
        }

        mpx::Error run(const mpx::Image& image, std::int64_t time, mpx::Result& out) override
        {
            Env env;
            if (!env.get()) return { mpx::InferenceFailed, "no Java environment" };
            jobject pixels = env->NewDirectByteBuffer(const_cast<std::uint8_t*>(image.pixels.data()), static_cast<jlong>(image.pixels.size()));
            jbyteArray answer = nullptr;
            if (pixels) answer = static_cast<jbyteArray>(env->CallObjectMethod(object_, g_java.run, pixels, image.width, image.height, static_cast<jlong>(time)));
            const std::string why = thrown(env.get());
            if (!why.empty() || !answer) return { mpx::InferenceFailed, "the analysis failed: " + (why.empty() ? std::string("out of memory") : why) };
            std::vector<std::uint8_t> bytes(static_cast<std::size_t>(env->GetArrayLength(answer)));
            env->GetByteArrayRegion(answer, 0, static_cast<jsize>(bytes.size()), reinterpret_cast<jbyte*>(bytes.data()));

            In in(bytes);
            out.items.resize(in.count(36));
            for (mpx::Item& it : out.items)
            {
                for (std::vector<float>* v : { &it.landmarks, &it.world, &it.transform, &it.box, &it.keypoints }) *v = in.floats(in.count(4));
                for (std::vector<mpx::Category>* v : { &it.handedness, &it.gestures, &it.objects, &it.blendshapes }) *v = in.categories();
                std::sort(it.blendshapes.begin(), it.blendshapes.end(), [](const mpx::Category& a, const mpx::Category& b) { return a.index < b.index; });
            }
            for (std::size_t n = in.count(8); n > 0 && in.ok(); --n)
            {
                out.mask_width = in.i32();
                out.mask_height = in.i32();
                if (out.mask_width <= 0 || out.mask_height <= 0) return { mpx::InferenceFailed, "MediaPipe gave an empty mask" };
                out.masks.push_back(in.floats(static_cast<std::size_t>(out.mask_width) * static_cast<std::size_t>(out.mask_height)));
            }
            if (!in.ok()) return { mpx::InferenceFailed, "the answer of GMMediaPipeEngine.java is damaged" };
            return {};
        }

        std::vector<std::string> labels() override { return labels_; }

    private:
        jobject object_ = nullptr;
        mpx::ModelBytes model_;
        std::vector<std::string> labels_;
    };
}  // namespace

extern "C" JNIEXPORT void JNICALL Java_com_gamemaker_mediapipe_GMMediaPipeEngine_nativeAttach(JNIEnv* env, jclass engine, jobject assets)
{
    if (g_java.ok) return;
    Java j;
    env->GetJavaVM(&j.vm);
    j.assets_ref = env->NewGlobalRef(assets);
    j.assets = AAssetManager_fromJava(env, j.assets_ref);
    j.engine = static_cast<jclass>(env->NewGlobalRef(engine));
    jclass s = env->FindClass("java/lang/String");
    j.string = static_cast<jclass>(env->NewGlobalRef(s));
    jclass o = env->FindClass("java/lang/Object");
    j.to_string = env->GetMethodID(o, "toString", "()Ljava/lang/String;");
    j.available = env->GetStaticMethodID(engine, "available", "()Ljava/lang/String;");
    j.create = env->GetMethodID(engine, "<init>", "(ILjava/nio/ByteBuffer;[I[F[Ljava/lang/String;[Ljava/lang/String;)V");
    j.run = env->GetMethodID(engine, "run", "(Ljava/nio/ByteBuffer;IIJ)[B");
    j.labels = env->GetMethodID(engine, "labels", "()[Ljava/lang/String;");
    j.close = env->GetMethodID(engine, "close", "()V");
    if (env->ExceptionCheck())
    {
        env->ExceptionDescribe();
        env->ExceptionClear();
        return;
    }
    j.ok = true;
    g_java = j;
}

namespace mpx::platform
{
    Error availability()
    {
        if (!g_java.ok) return { LibraryMissing, "GMMediaPipeEngine.java is not in the app" };
        Env env;
        if (!env.get()) return { NotSupported, "no Java environment" };
        const std::string why = text(env.get(), static_cast<jstring>(env->CallStaticObjectMethod(g_java.engine, g_java.available)));
        if (!why.empty()) return { NotSupported, why };
        return {};
    }

    std::string library_version() { return g_java.ok ? "0.10.33" : ""; }

    std::unique_ptr<Engine> make_engine() { return std::make_unique<AndroidEngine>(); }

    int image_channels() { return 4; }

    // Included files are assets of the APK. GameMaker stores them with lower-case names
    bool read_file(const std::string& path, std::vector<std::uint8_t>& out)
    {
        if (!g_java.assets) return false;
        std::string lower = path;
        std::transform(lower.begin(), lower.end(), lower.begin(), [](unsigned char c) { return static_cast<char>(c >= 'A' && c <= 'Z' ? c + 32 : c); });
        for (const std::string& name : { path, lower })
        {
            AAsset* a = AAssetManager_open(g_java.assets, name.c_str(), AASSET_MODE_STREAMING);
            if (!a) continue;
            out.resize(static_cast<std::size_t>(AAsset_getLength64(a)));
            std::size_t done = 0;
            while (done < out.size())
            {
                const int n = AAsset_read(a, out.data() + done, out.size() - done);
                if (n <= 0) break;
                done += static_cast<std::size_t>(n);
            }
            AAsset_close(a);
            if (done == out.size()) return true;
        }
        return false;
    }
}  // namespace mpx::platform
