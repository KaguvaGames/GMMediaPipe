package com.gamemaker.ExtensionCore.ExtBridge;
import java.lang.String;
import java.nio.ByteBuffer;
import ${YYAndroidPackageName}.GMExtUtils;

public final class GMMediaPipeBridge {
    static {
        // this is the extension lib name
        System.loadLibrary("GMMediaPipe");
        nativeRegister();
    }
    // this registers the native functions on the C++ layer
    private static native void nativeRegister();

    public static String __EXT_JAVA__GetExtensionOption(String extName, String optName)
    {
        return GMExtUtils.GetExtensionOption(extName, optName);
    }

    public static native double __EXT_JNI__GMMediaPipe_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__GMMediaPipe_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native String __EXT_JNI__mediapipe_get_version();
    public static native String __EXT_JNI__mediapipe_get_library_version();
    public static native double __EXT_JNI__mediapipe_get_availability();
    public static native String __EXT_JNI__mediapipe_last_error();
    public static native double __EXT_JNI__mediapipe_task_create(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mediapipe_task_create_from_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mediapipe_task_set_listener(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mediapipe_task_clear_listener(double task);
    public static native double __EXT_JNI__mediapipe_task_destroy(double task);
    public static native double __EXT_JNI__mediapipe_destroy_all();
    public static native double __EXT_JNI__mediapipe_task_is_valid(double task);
    public static native double __EXT_JNI__mediapipe_task_is_ready(double task);
    public static native double __EXT_JNI__mediapipe_task_get_stats(double task, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__mediapipe_task_label_count(double task);
    public static native String __EXT_JNI__mediapipe_task_get_label(double task, double index);
    public static native double __EXT_JNI__mediapipe_detect_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mediapipe_submit_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mediapipe_task_set_camera(double task, double camera);
    public static native double __EXT_JNI__mediapipe_task_get_camera(double task);
    public static native double __EXT_JNI__mediapipe_result_is_valid(double result);
    public static native double __EXT_JNI__mediapipe_result_free(double result);
    public static native double __EXT_JNI__mediapipe_result_get_info(double result, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__mediapipe_result_data_count(double result, double data, double item);
    public static native double __EXT_JNI__mediapipe_result_read(ByteBuffer __arg_buffer, double __arg_buffer_length);
    public static native double __EXT_JNI__mediapipe_result_category_count(double result, double kind, double item);
    public static native double __EXT_JNI__mediapipe_result_get_category(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length);
    public static native double __EXT_JNI__mediapipe_result_read_mask(ByteBuffer __arg_buffer, double __arg_buffer_length);
}