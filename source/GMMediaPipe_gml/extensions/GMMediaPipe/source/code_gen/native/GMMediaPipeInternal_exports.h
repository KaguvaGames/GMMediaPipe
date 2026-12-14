// ##### extgen :: Auto-generated file do not edit!! #####

#pragma once
#include "core/GMExtUtils.h"

// Internal function used for fetching dispatched function calls to GML
GMEXPORT double __EXT_NATIVE__GMMediaPipe_invocation_handler(char* __ret_buffer, double __ret_buffer_length);

// Internal function used for queueing buffers to native code
GMEXPORT double __EXT_NATIVE__GMMediaPipe_queue_buffer(char* __arg_buffer, double __arg_buffer_length);

GMEXPORT char* __EXT_NATIVE__mediapipe_get_version();
GMEXPORT char* __EXT_NATIVE__mediapipe_get_library_version();
GMEXPORT double __EXT_NATIVE__mediapipe_get_availability();
GMEXPORT char* __EXT_NATIVE__mediapipe_last_error();
GMEXPORT double __EXT_NATIVE__mediapipe_task_create(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mediapipe_task_create_from_buffer(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mediapipe_task_set_listener(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mediapipe_task_clear_listener(double task);
GMEXPORT double __EXT_NATIVE__mediapipe_task_destroy(double task);
GMEXPORT double __EXT_NATIVE__mediapipe_destroy_all();
GMEXPORT double __EXT_NATIVE__mediapipe_task_is_valid(double task);
GMEXPORT double __EXT_NATIVE__mediapipe_task_is_ready(double task);
GMEXPORT double __EXT_NATIVE__mediapipe_task_get_stats(double task, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__mediapipe_task_label_count(double task);
GMEXPORT char* __EXT_NATIVE__mediapipe_task_get_label(double task, double index);
GMEXPORT double __EXT_NATIVE__mediapipe_detect_buffer(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mediapipe_submit_buffer(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mediapipe_task_set_camera(double task, double camera);
GMEXPORT double __EXT_NATIVE__mediapipe_task_get_camera(double task);
GMEXPORT double __EXT_NATIVE__mediapipe_result_is_valid(double result);
GMEXPORT double __EXT_NATIVE__mediapipe_result_free(double result);
GMEXPORT double __EXT_NATIVE__mediapipe_result_get_info(double result, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__mediapipe_result_data_count(double result, double data, double item);
GMEXPORT double __EXT_NATIVE__mediapipe_result_read(char* __arg_buffer, double __arg_buffer_length);
GMEXPORT double __EXT_NATIVE__mediapipe_result_category_count(double result, double kind, double item);
GMEXPORT double __EXT_NATIVE__mediapipe_result_get_category(char* __arg_buffer, double __arg_buffer_length, char* __ret_buffer, double __ret_buffer_length);
GMEXPORT double __EXT_NATIVE__mediapipe_result_read_mask(char* __arg_buffer, double __arg_buffer_length);

