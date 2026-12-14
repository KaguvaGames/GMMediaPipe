package ${YYAndroidPackageName};
import static com.gamemaker.ExtensionCore.ExtBridge.GMMediaPipeBridge.*;
import java.lang.String;
import java.nio.ByteBuffer;

public class GMMediaPipeInternal extends RunnerSocial {
    public double __EXT_NATIVE__GMMediaPipe_invocation_handler(ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__GMMediaPipe_invocation_handler(__ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__GMMediaPipe_queue_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__GMMediaPipe_queue_buffer(__arg_buffer, __arg_buffer_length);
    }
    public String __EXT_NATIVE__mediapipe_get_version()
    {
        return __EXT_JNI__mediapipe_get_version();
    }
    public String __EXT_NATIVE__mediapipe_get_library_version()
    {
        return __EXT_JNI__mediapipe_get_library_version();
    }
    public double __EXT_NATIVE__mediapipe_get_availability()
    {
        return __EXT_JNI__mediapipe_get_availability();
    }
    public String __EXT_NATIVE__mediapipe_last_error()
    {
        return __EXT_JNI__mediapipe_last_error();
    }
    public double __EXT_NATIVE__mediapipe_task_create(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mediapipe_task_create(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mediapipe_task_create_from_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mediapipe_task_create_from_buffer(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mediapipe_task_set_listener(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mediapipe_task_set_listener(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mediapipe_task_clear_listener(double task)
    {
        return __EXT_JNI__mediapipe_task_clear_listener(task);
    }
    public double __EXT_NATIVE__mediapipe_task_destroy(double task)
    {
        return __EXT_JNI__mediapipe_task_destroy(task);
    }
    public double __EXT_NATIVE__mediapipe_destroy_all()
    {
        return __EXT_JNI__mediapipe_destroy_all();
    }
    public double __EXT_NATIVE__mediapipe_task_is_valid(double task)
    {
        return __EXT_JNI__mediapipe_task_is_valid(task);
    }
    public double __EXT_NATIVE__mediapipe_task_is_ready(double task)
    {
        return __EXT_JNI__mediapipe_task_is_ready(task);
    }
    public double __EXT_NATIVE__mediapipe_task_get_stats(double task, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__mediapipe_task_get_stats(task, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__mediapipe_task_label_count(double task)
    {
        return __EXT_JNI__mediapipe_task_label_count(task);
    }
    public String __EXT_NATIVE__mediapipe_task_get_label(double task, double index)
    {
        return __EXT_JNI__mediapipe_task_get_label(task, index);
    }
    public double __EXT_NATIVE__mediapipe_detect_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mediapipe_detect_buffer(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mediapipe_submit_buffer(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mediapipe_submit_buffer(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mediapipe_task_set_camera(double task, double camera)
    {
        return __EXT_JNI__mediapipe_task_set_camera(task, camera);
    }
    public double __EXT_NATIVE__mediapipe_task_get_camera(double task)
    {
        return __EXT_JNI__mediapipe_task_get_camera(task);
    }
    public double __EXT_NATIVE__mediapipe_result_is_valid(double result)
    {
        return __EXT_JNI__mediapipe_result_is_valid(result);
    }
    public double __EXT_NATIVE__mediapipe_result_free(double result)
    {
        return __EXT_JNI__mediapipe_result_free(result);
    }
    public double __EXT_NATIVE__mediapipe_result_get_info(double result, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__mediapipe_result_get_info(result, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__mediapipe_result_data_count(double result, double data, double item)
    {
        return __EXT_JNI__mediapipe_result_data_count(result, data, item);
    }
    public double __EXT_NATIVE__mediapipe_result_read(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mediapipe_result_read(__arg_buffer, __arg_buffer_length);
    }
    public double __EXT_NATIVE__mediapipe_result_category_count(double result, double kind, double item)
    {
        return __EXT_JNI__mediapipe_result_category_count(result, kind, item);
    }
    public double __EXT_NATIVE__mediapipe_result_get_category(ByteBuffer __arg_buffer, double __arg_buffer_length, ByteBuffer __ret_buffer, double __ret_buffer_length)
    {
        return __EXT_JNI__mediapipe_result_get_category(__arg_buffer, __arg_buffer_length, __ret_buffer, __ret_buffer_length);
    }
    public double __EXT_NATIVE__mediapipe_result_read_mask(ByteBuffer __arg_buffer, double __arg_buffer_length)
    {
        return __EXT_JNI__mediapipe_result_read_mask(__arg_buffer, __arg_buffer_length);
    }
}