/**
 * @function_partial mediapipe_get_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial mediapipe_get_library_version
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial mediapipe_get_availability
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_last_error
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial mediapipe_task_create
 * @param {Real} task_type
 * @param {String} model_path
 * @param {Struct.MediaPipeOptions} [options]
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_task_create_from_buffer
 * @param {Real} task_type
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} size
 * @param {Struct.MediaPipeOptions} [options]
 * @param {Function} callback
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_task_set_listener
 * @param {Real} task
 * @param {Function} listener
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_task_clear_listener
 * @param {Real} task
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_task_destroy
 * @param {Real} task
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_destroy_all
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_task_is_valid
 * @param {Real} task
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mediapipe_task_is_ready
 * @param {Real} task
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mediapipe_task_get_stats
 * @param {Real} task
 * @returns {Struct.MediaPipeStats}
 * @function_end
 */

/**
 * @function_partial mediapipe_task_label_count
 * @param {Real} task
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_task_get_label
 * @param {Real} task
 * @param {Real} index
 * @returns {String}
 * @function_end
 */

/**
 * @function_partial mediapipe_detect_buffer
 * @param {Real} task
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} width
 * @param {Real} height
 * @param {Real} stride
 * @param {Real} format
 * @param {Real} rotation
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_submit_buffer
 * @param {Real} task
 * @param {Buffer} buffer
 * @param {Real} offset
 * @param {Real} width
 * @param {Real} height
 * @param {Real} stride
 * @param {Real} format
 * @param {Real} rotation
 * @param {Real} timestamp
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_task_set_camera
 * @param {Real} task
 * @param {Real} camera
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_task_get_camera
 * @param {Real} task
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_result_is_valid
 * @param {Real} result
 * @returns {Bool}
 * @function_end
 */

/**
 * @function_partial mediapipe_result_free
 * @param {Real} result
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_result_get_info
 * @param {Real} result
 * @returns {Struct.MediaPipeResultInfo}
 * @function_end
 */

/**
 * @function_partial mediapipe_result_data_count
 * @param {Real} result
 * @param {Real} data
 * @param {Real} item
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_result_read
 * @param {Real} result
 * @param {Real} data
 * @param {Real} item
 * @param {Buffer} buffer
 * @param {Real} offset
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_result_category_count
 * @param {Real} result
 * @param {Real} kind
 * @param {Real} item
 * @returns {Real}
 * @function_end
 */

/**
 * @function_partial mediapipe_result_get_category
 * @param {Real} result
 * @param {Real} kind
 * @param {Real} item
 * @param {Real} rank
 * @returns {Struct.MediaPipeCategory}
 * @function_end
 */

/**
 * @function_partial mediapipe_result_read_mask
 * @param {Real} result
 * @param {Real} mask
 * @param {Real} format
 * @param {Buffer} buffer
 * @param {Real} offset
 * @returns {Real}
 * @function_end
 */

/**
 * @struct_partial MediaPipeOptions
 * @member {Real} [mode]
 * @member {Real} [delegate]
 * @member {Real} [max_results]
 * @member {Real} [min_detection_confidence]
 * @member {Real} [min_presence_confidence]
 * @member {Real} [min_tracking_confidence]
 * @member {Real} [min_suppression_threshold]
 * @member {Bool} [blendshapes]
 * @member {Bool} [transforms]
 * @member {Bool} [pose_masks]
 * @member {Bool} [confidence_masks]
 * @member {Bool} [category_mask]
 * @member {String} [allow]
 * @member {String} [deny]
 * @struct_end
 */

/**
 * @struct_partial MediaPipeTaskInfo
 * @member {Real} task
 * @member {Real} task_type
 * @member {Bool} success
 * @member {Real} status
 * @member {String} error_message
 * @member {Real} load_ms
 * @struct_end
 */

/**
 * @struct_partial MediaPipeResultInfo
 * @member {Real} task
 * @member {Real} result
 * @member {Real} task_type
 * @member {Bool} success
 * @member {Real} status
 * @member {String} error_message
 * @member {Real} item_count
 * @member {Real} landmark_count
 * @member {Real} mask_count
 * @member {Bool} has_category_mask
 * @member {Real} mask_width
 * @member {Real} mask_height
 * @member {Real} image_width
 * @member {Real} image_height
 * @member {Real} rotation
 * @member {Bool} mirrored
 * @member {Real} timestamp
 * @member {Real} inference_ms
 * @struct_end
 */

/**
 * @struct_partial MediaPipeCategory
 * @member {Bool} found
 * @member {Real} category_index
 * @member {Real} score
 * @member {String} category_name
 * @struct_end
 */

/**
 * @struct_partial MediaPipeStats
 * @member {Real} submitted
 * @member {Real} processed
 * @member {Real} dropped
 * @member {Real} failed
 * @member {Bool} working
 * @member {Real} last_ms
 * @member {Real} average_ms
 * @struct_end
 */

/**
 * @enum_partial MediaPipeStatus
 * @member Ok
 * @member NotSupported
 * @member LibraryMissing
 * @member InvalidHandle
 * @member InvalidArgument
 * @member ModelNotFound
 * @member ModelInvalid
 * @member NotReady
 * @member WrongMode
 * @member BufferTooSmall
 * @member OutOfRange
 * @member NoData
 * @member InferenceFailed
 * @member Cancelled
 * @member TooMany
 * @member CameraNotFound
 * @enum_end
 */

/**
 * @enum_partial MediaPipeTask
 * @member HandLandmarker
 * @member GestureRecognizer
 * @member PoseLandmarker
 * @member FaceLandmarker
 * @member FaceDetector
 * @member ObjectDetector
 * @member ImageSegmenter
 * @enum_end
 */

/**
 * @enum_partial MediaPipeMode
 * @member Image
 * @member Live
 * @enum_end
 */

/**
 * @enum_partial MediaPipeDelegate
 * @member Cpu
 * @member Gpu
 * @enum_end
 */

/**
 * @enum_partial MediaPipeFormat
 * @member Rgba8
 * @member Bgra8
 * @member Rgb8
 * @member Gray8
 * @member Nv12
 * @member Nv21
 * @member I420
 * @member Yuy2
 * @enum_end
 */

/**
 * @enum_partial MediaPipeData
 * @member Landmarks
 * @member WorldLandmarks
 * @member Blendshapes
 * @member Transform
 * @member Box
 * @member Keypoints
 * @enum_end
 */

/**
 * @enum_partial MediaPipeCategoryKind
 * @member Handedness
 * @member Gesture
 * @member Object
 * @member Blendshape
 * @enum_end
 */

/**
 * @enum_partial MediaPipeMaskFormat
 * @member Rgba8
 * @member Gray8
 * @member Float32
 * @enum_end
 */

