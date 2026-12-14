// ##### extgen :: Auto-generated file do not edit!! #####

#import <Foundation/Foundation.h>

@interface GMMediaPipeInternal : NSObject
- (char*)__EXT_NATIVE__mediapipe_get_version;
- (char*)__EXT_NATIVE__mediapipe_get_library_version;
- (double)__EXT_NATIVE__mediapipe_get_availability;
- (char*)__EXT_NATIVE__mediapipe_last_error;
- (double)__EXT_NATIVE__mediapipe_task_create:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mediapipe_task_create_from_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mediapipe_task_set_listener:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mediapipe_task_clear_listener:(double)task;
- (double)__EXT_NATIVE__mediapipe_task_destroy:(double)task;
- (double)__EXT_NATIVE__mediapipe_destroy_all;
- (double)__EXT_NATIVE__mediapipe_task_is_valid:(double)task;
- (double)__EXT_NATIVE__mediapipe_task_is_ready:(double)task;
- (double)__EXT_NATIVE__mediapipe_task_get_stats:(double)task arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__mediapipe_task_label_count:(double)task;
- (char*)__EXT_NATIVE__mediapipe_task_get_label:(double)task arg1:(double)index;
- (double)__EXT_NATIVE__mediapipe_detect_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mediapipe_submit_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mediapipe_task_set_camera:(double)task arg1:(double)camera;
- (double)__EXT_NATIVE__mediapipe_task_get_camera:(double)task;
- (double)__EXT_NATIVE__mediapipe_result_is_valid:(double)result;
- (double)__EXT_NATIVE__mediapipe_result_free:(double)result;
- (double)__EXT_NATIVE__mediapipe_result_get_info:(double)result arg1:(char*)__ret_buffer arg2:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__mediapipe_result_data_count:(double)result arg1:(double)data arg2:(double)item;
- (double)__EXT_NATIVE__mediapipe_result_read:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__mediapipe_result_category_count:(double)result arg1:(double)kind arg2:(double)item;
- (double)__EXT_NATIVE__mediapipe_result_get_category:(char*)__arg_buffer arg1:(double)__arg_buffer_length arg2:(char*)__ret_buffer arg3:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__mediapipe_result_read_mask:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
- (double)__EXT_NATIVE__GMMediaPipe_invocation_handler:(char*)__ret_buffer arg1:(double)__ret_buffer_length;
- (double)__EXT_NATIVE__GMMediaPipe_queue_buffer:(char*)__arg_buffer arg1:(double)__arg_buffer_length;
@end

