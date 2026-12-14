// ##### extgen :: Auto-generated file do not edit!! #####

// #####################################################################
// # Macros
// #####################################################################

// #####################################################################
// # Enums
// #####################################################################

enum MediaPipeStatus
{
    Ok = 0,
    NotSupported = -1,
    LibraryMissing = -2,
    InvalidHandle = -3,
    InvalidArgument = -4,
    ModelNotFound = -5,
    ModelInvalid = -6,
    NotReady = -7,
    WrongMode = -8,
    BufferTooSmall = -9,
    OutOfRange = -10,
    NoData = -11,
    InferenceFailed = -12,
    Cancelled = -13,
    TooMany = -14,
    CameraNotFound = -15
}

enum MediaPipeTask
{
    HandLandmarker = 0,
    GestureRecognizer = 1,
    PoseLandmarker = 2,
    FaceLandmarker = 3,
    FaceDetector = 4,
    ObjectDetector = 5,
    ImageSegmenter = 6
}

enum MediaPipeMode
{
    Image = 0,
    Live = 1
}

enum MediaPipeDelegate
{
    Cpu = 0,
    Gpu = 1
}

enum MediaPipeFormat
{
    Rgba8 = 0,
    Bgra8 = 1,
    Rgb8 = 2,
    Gray8 = 3,
    Nv12 = 4,
    Nv21 = 5,
    I420 = 6,
    Yuy2 = 7
}

enum MediaPipeData
{
    Landmarks = 0,
    WorldLandmarks = 1,
    Blendshapes = 2,
    Transform = 3,
    Box = 4,
    Keypoints = 5
}

enum MediaPipeCategoryKind
{
    Handedness = 0,
    Gesture = 1,
    Object = 2,
    Blendshape = 3
}

enum MediaPipeMaskFormat
{
    Rgba8 = 0,
    Gray8 = 1,
    Float32 = 2
}

// #####################################################################
// # Constructors
// #####################################################################

/**
 * @returns {Struct.MediaPipeOptions}
 */
function MediaPipeOptions() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 1117211275;

    self.mode = undefined;
    self.delegate = undefined;
    self.max_results = undefined;
    self.min_detection_confidence = undefined;
    self.min_presence_confidence = undefined;
    self.min_tracking_confidence = undefined;
    self.min_suppression_threshold = undefined;
    self.blendshapes = undefined;
    self.transforms = undefined;
    self.pose_masks = undefined;
    self.confidence_masks = undefined;
    self.category_mask = undefined;
    self.allow = undefined;
    self.deny = undefined;

}

/**
 * @returns {Struct.MediaPipeTaskInfo}
 */
function MediaPipeTaskInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 3254420790;

    self.task = undefined;
    self.task_type = undefined;
    self.success = undefined;
    self.status = undefined;
    self.error_message = undefined;
    self.load_ms = undefined;

}

/**
 * @returns {Struct.MediaPipeResultInfo}
 */
function MediaPipeResultInfo() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 2473561862;

    self.task = undefined;
    self.result = undefined;
    self.task_type = undefined;
    self.success = undefined;
    self.status = undefined;
    self.error_message = undefined;
    self.item_count = undefined;
    self.landmark_count = undefined;
    self.mask_count = undefined;
    self.has_category_mask = undefined;
    self.mask_width = undefined;
    self.mask_height = undefined;
    self.image_width = undefined;
    self.image_height = undefined;
    self.rotation = undefined;
    self.mirrored = undefined;
    self.timestamp = undefined;
    self.inference_ms = undefined;

}

/**
 * @returns {Struct.MediaPipeCategory}
 */
function MediaPipeCategory() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 1078703587;

    self.found = undefined;
    self.category_index = undefined;
    self.score = undefined;
    self.category_name = undefined;

}

/**
 * @returns {Struct.MediaPipeStats}
 */
function MediaPipeStats() constructor
{
    /**
     * Internally generated hash for quick validation
     * @ignore
     */
    static __uid = 3567073122;

    self.submitted = undefined;
    self.processed = undefined;
    self.dropped = undefined;
    self.failed = undefined;
    self.working = undefined;
    self.last_ms = undefined;
    self.average_ms = undefined;

}

// #####################################################################
// # Codecs
// #####################################################################

/**
 * @func __MediaPipeOptions_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.MediaPipeOptions} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __MediaPipeOptions_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: mode, type: optional<Float64>
        if (is_undefined(self.mode))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.mode)) show_error($"{_where} :: self.mode expected number", true);
            buffer_write(_buffer, buffer_f64, self.mode);
        }

        // field: delegate, type: optional<Float64>
        if (is_undefined(self.delegate))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.delegate)) show_error($"{_where} :: self.delegate expected number", true);
            buffer_write(_buffer, buffer_f64, self.delegate);
        }

        // field: max_results, type: optional<Float64>
        if (is_undefined(self.max_results))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.max_results)) show_error($"{_where} :: self.max_results expected number", true);
            buffer_write(_buffer, buffer_f64, self.max_results);
        }

        // field: min_detection_confidence, type: optional<Float64>
        if (is_undefined(self.min_detection_confidence))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.min_detection_confidence)) show_error($"{_where} :: self.min_detection_confidence expected number", true);
            buffer_write(_buffer, buffer_f64, self.min_detection_confidence);
        }

        // field: min_presence_confidence, type: optional<Float64>
        if (is_undefined(self.min_presence_confidence))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.min_presence_confidence)) show_error($"{_where} :: self.min_presence_confidence expected number", true);
            buffer_write(_buffer, buffer_f64, self.min_presence_confidence);
        }

        // field: min_tracking_confidence, type: optional<Float64>
        if (is_undefined(self.min_tracking_confidence))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.min_tracking_confidence)) show_error($"{_where} :: self.min_tracking_confidence expected number", true);
            buffer_write(_buffer, buffer_f64, self.min_tracking_confidence);
        }

        // field: min_suppression_threshold, type: optional<Float64>
        if (is_undefined(self.min_suppression_threshold))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_numeric(self.min_suppression_threshold)) show_error($"{_where} :: self.min_suppression_threshold expected number", true);
            buffer_write(_buffer, buffer_f64, self.min_suppression_threshold);
        }

        // field: blendshapes, type: optional<Bool>
        if (is_undefined(self.blendshapes))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.blendshapes)) show_error($"{_where} :: self.blendshapes expected bool", true);
            buffer_write(_buffer, buffer_bool, self.blendshapes);
        }

        // field: transforms, type: optional<Bool>
        if (is_undefined(self.transforms))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.transforms)) show_error($"{_where} :: self.transforms expected bool", true);
            buffer_write(_buffer, buffer_bool, self.transforms);
        }

        // field: pose_masks, type: optional<Bool>
        if (is_undefined(self.pose_masks))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.pose_masks)) show_error($"{_where} :: self.pose_masks expected bool", true);
            buffer_write(_buffer, buffer_bool, self.pose_masks);
        }

        // field: confidence_masks, type: optional<Bool>
        if (is_undefined(self.confidence_masks))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.confidence_masks)) show_error($"{_where} :: self.confidence_masks expected bool", true);
            buffer_write(_buffer, buffer_bool, self.confidence_masks);
        }

        // field: category_mask, type: optional<Bool>
        if (is_undefined(self.category_mask))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_bool(self.category_mask)) show_error($"{_where} :: self.category_mask expected bool", true);
            buffer_write(_buffer, buffer_bool, self.category_mask);
        }

        // field: allow, type: optional<String>
        if (is_undefined(self.allow))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.allow)) show_error($"{_where} :: self.allow expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.allow));
            buffer_write(_buffer, buffer_string, self.allow);
        }

        // field: deny, type: optional<String>
        if (is_undefined(self.deny))
        {
            buffer_write(_buffer, buffer_bool, false);
        }
        else
        {
            buffer_write(_buffer, buffer_bool, true);
            if (!is_string(self.deny)) show_error($"{_where} :: self.deny expected string", true);
            buffer_write(_buffer, buffer_u32, string_byte_length(self.deny));
            buffer_write(_buffer, buffer_string, self.deny);
        }

    }
}

/**
 * @func __MediaPipeOptions_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.MediaPipeOptions}
 * @ignore
 */
function __MediaPipeOptions_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new MediaPipeOptions();
    with (_inst)
    {
        // field: mode, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.mode = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.mode = undefined;
        }

        // field: delegate, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.delegate = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.delegate = undefined;
        }

        // field: max_results, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.max_results = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.max_results = undefined;
        }

        // field: min_detection_confidence, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.min_detection_confidence = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.min_detection_confidence = undefined;
        }

        // field: min_presence_confidence, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.min_presence_confidence = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.min_presence_confidence = undefined;
        }

        // field: min_tracking_confidence, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.min_tracking_confidence = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.min_tracking_confidence = undefined;
        }

        // field: min_suppression_threshold, type: optional<Float64>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.min_suppression_threshold = buffer_read(_buffer, buffer_f64);
        }
        else
        {
            self.min_suppression_threshold = undefined;
        }

        // field: blendshapes, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.blendshapes = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.blendshapes = undefined;
        }

        // field: transforms, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.transforms = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.transforms = undefined;
        }

        // field: pose_masks, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.pose_masks = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.pose_masks = undefined;
        }

        // field: confidence_masks, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.confidence_masks = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.confidence_masks = undefined;
        }

        // field: category_mask, type: optional<Bool>
        if (buffer_read(_buffer, buffer_bool))
        {
            self.category_mask = bool(buffer_read(_buffer, buffer_bool));
        }
        else
        {
            self.category_mask = undefined;
        }

        // field: allow, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.allow = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.allow = undefined;
        }

        // field: deny, type: optional<String>
        if (buffer_read(_buffer, buffer_bool))
        {
            buffer_read(_buffer, buffer_u32);
            self.deny = buffer_read(_buffer, buffer_string);
        }
        else
        {
            self.deny = undefined;
        }

    }

    return _inst;
}

/**
 * @func __MediaPipeTaskInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.MediaPipeTaskInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __MediaPipeTaskInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: task, type: Int32
        if (!is_numeric(self.task)) show_error($"{_where} :: self.task expected number", true);
        buffer_write(_buffer, buffer_s32, self.task);

        // field: task_type, type: Int32
        if (!is_numeric(self.task_type)) show_error($"{_where} :: self.task_type expected number", true);
        buffer_write(_buffer, buffer_s32, self.task_type);

        // field: success, type: Bool
        if (!is_bool(self.success)) show_error($"{_where} :: self.success expected bool", true);
        buffer_write(_buffer, buffer_bool, self.success);

        // field: status, type: Int32
        if (!is_numeric(self.status)) show_error($"{_where} :: self.status expected number", true);
        buffer_write(_buffer, buffer_s32, self.status);

        // field: error_message, type: String
        if (!is_string(self.error_message)) show_error($"{_where} :: self.error_message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.error_message));
        buffer_write(_buffer, buffer_string, self.error_message);

        // field: load_ms, type: Float64
        if (!is_numeric(self.load_ms)) show_error($"{_where} :: self.load_ms expected number", true);
        buffer_write(_buffer, buffer_f64, self.load_ms);

    }
}

/**
 * @func __MediaPipeTaskInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.MediaPipeTaskInfo}
 * @ignore
 */
function __MediaPipeTaskInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new MediaPipeTaskInfo();
    with (_inst)
    {
        // field: task, type: Int32
        self.task = buffer_read(_buffer, buffer_s32);

        // field: task_type, type: Int32
        self.task_type = buffer_read(_buffer, buffer_s32);

        // field: success, type: Bool
        self.success = bool(buffer_read(_buffer, buffer_bool));

        // field: status, type: Int32
        self.status = buffer_read(_buffer, buffer_s32);

        // field: error_message, type: String
        buffer_read(_buffer, buffer_u32);
        self.error_message = buffer_read(_buffer, buffer_string);

        // field: load_ms, type: Float64
        self.load_ms = buffer_read(_buffer, buffer_f64);

    }

    return _inst;
}

/**
 * @func __MediaPipeResultInfo_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.MediaPipeResultInfo} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __MediaPipeResultInfo_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: task, type: Int32
        if (!is_numeric(self.task)) show_error($"{_where} :: self.task expected number", true);
        buffer_write(_buffer, buffer_s32, self.task);

        // field: result, type: Int32
        if (!is_numeric(self.result)) show_error($"{_where} :: self.result expected number", true);
        buffer_write(_buffer, buffer_s32, self.result);

        // field: task_type, type: Int32
        if (!is_numeric(self.task_type)) show_error($"{_where} :: self.task_type expected number", true);
        buffer_write(_buffer, buffer_s32, self.task_type);

        // field: success, type: Bool
        if (!is_bool(self.success)) show_error($"{_where} :: self.success expected bool", true);
        buffer_write(_buffer, buffer_bool, self.success);

        // field: status, type: Int32
        if (!is_numeric(self.status)) show_error($"{_where} :: self.status expected number", true);
        buffer_write(_buffer, buffer_s32, self.status);

        // field: error_message, type: String
        if (!is_string(self.error_message)) show_error($"{_where} :: self.error_message expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.error_message));
        buffer_write(_buffer, buffer_string, self.error_message);

        // field: item_count, type: Int32
        if (!is_numeric(self.item_count)) show_error($"{_where} :: self.item_count expected number", true);
        buffer_write(_buffer, buffer_s32, self.item_count);

        // field: landmark_count, type: Int32
        if (!is_numeric(self.landmark_count)) show_error($"{_where} :: self.landmark_count expected number", true);
        buffer_write(_buffer, buffer_s32, self.landmark_count);

        // field: mask_count, type: Int32
        if (!is_numeric(self.mask_count)) show_error($"{_where} :: self.mask_count expected number", true);
        buffer_write(_buffer, buffer_s32, self.mask_count);

        // field: has_category_mask, type: Bool
        if (!is_bool(self.has_category_mask)) show_error($"{_where} :: self.has_category_mask expected bool", true);
        buffer_write(_buffer, buffer_bool, self.has_category_mask);

        // field: mask_width, type: Int32
        if (!is_numeric(self.mask_width)) show_error($"{_where} :: self.mask_width expected number", true);
        buffer_write(_buffer, buffer_s32, self.mask_width);

        // field: mask_height, type: Int32
        if (!is_numeric(self.mask_height)) show_error($"{_where} :: self.mask_height expected number", true);
        buffer_write(_buffer, buffer_s32, self.mask_height);

        // field: image_width, type: Int32
        if (!is_numeric(self.image_width)) show_error($"{_where} :: self.image_width expected number", true);
        buffer_write(_buffer, buffer_s32, self.image_width);

        // field: image_height, type: Int32
        if (!is_numeric(self.image_height)) show_error($"{_where} :: self.image_height expected number", true);
        buffer_write(_buffer, buffer_s32, self.image_height);

        // field: rotation, type: Int32
        if (!is_numeric(self.rotation)) show_error($"{_where} :: self.rotation expected number", true);
        buffer_write(_buffer, buffer_s32, self.rotation);

        // field: mirrored, type: Bool
        if (!is_bool(self.mirrored)) show_error($"{_where} :: self.mirrored expected bool", true);
        buffer_write(_buffer, buffer_bool, self.mirrored);

        // field: timestamp, type: Float64
        if (!is_numeric(self.timestamp)) show_error($"{_where} :: self.timestamp expected number", true);
        buffer_write(_buffer, buffer_f64, self.timestamp);

        // field: inference_ms, type: Float64
        if (!is_numeric(self.inference_ms)) show_error($"{_where} :: self.inference_ms expected number", true);
        buffer_write(_buffer, buffer_f64, self.inference_ms);

    }
}

/**
 * @func __MediaPipeResultInfo_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.MediaPipeResultInfo}
 * @ignore
 */
function __MediaPipeResultInfo_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new MediaPipeResultInfo();
    with (_inst)
    {
        // field: task, type: Int32
        self.task = buffer_read(_buffer, buffer_s32);

        // field: result, type: Int32
        self.result = buffer_read(_buffer, buffer_s32);

        // field: task_type, type: Int32
        self.task_type = buffer_read(_buffer, buffer_s32);

        // field: success, type: Bool
        self.success = bool(buffer_read(_buffer, buffer_bool));

        // field: status, type: Int32
        self.status = buffer_read(_buffer, buffer_s32);

        // field: error_message, type: String
        buffer_read(_buffer, buffer_u32);
        self.error_message = buffer_read(_buffer, buffer_string);

        // field: item_count, type: Int32
        self.item_count = buffer_read(_buffer, buffer_s32);

        // field: landmark_count, type: Int32
        self.landmark_count = buffer_read(_buffer, buffer_s32);

        // field: mask_count, type: Int32
        self.mask_count = buffer_read(_buffer, buffer_s32);

        // field: has_category_mask, type: Bool
        self.has_category_mask = bool(buffer_read(_buffer, buffer_bool));

        // field: mask_width, type: Int32
        self.mask_width = buffer_read(_buffer, buffer_s32);

        // field: mask_height, type: Int32
        self.mask_height = buffer_read(_buffer, buffer_s32);

        // field: image_width, type: Int32
        self.image_width = buffer_read(_buffer, buffer_s32);

        // field: image_height, type: Int32
        self.image_height = buffer_read(_buffer, buffer_s32);

        // field: rotation, type: Int32
        self.rotation = buffer_read(_buffer, buffer_s32);

        // field: mirrored, type: Bool
        self.mirrored = bool(buffer_read(_buffer, buffer_bool));

        // field: timestamp, type: Float64
        self.timestamp = buffer_read(_buffer, buffer_f64);

        // field: inference_ms, type: Float64
        self.inference_ms = buffer_read(_buffer, buffer_f64);

    }

    return _inst;
}

/**
 * @func __MediaPipeCategory_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.MediaPipeCategory} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __MediaPipeCategory_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: found, type: Bool
        if (!is_bool(self.found)) show_error($"{_where} :: self.found expected bool", true);
        buffer_write(_buffer, buffer_bool, self.found);

        // field: category_index, type: Int32
        if (!is_numeric(self.category_index)) show_error($"{_where} :: self.category_index expected number", true);
        buffer_write(_buffer, buffer_s32, self.category_index);

        // field: score, type: Float64
        if (!is_numeric(self.score)) show_error($"{_where} :: self.score expected number", true);
        buffer_write(_buffer, buffer_f64, self.score);

        // field: category_name, type: String
        if (!is_string(self.category_name)) show_error($"{_where} :: self.category_name expected string", true);
        buffer_write(_buffer, buffer_u32, string_byte_length(self.category_name));
        buffer_write(_buffer, buffer_string, self.category_name);

    }
}

/**
 * @func __MediaPipeCategory_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.MediaPipeCategory}
 * @ignore
 */
function __MediaPipeCategory_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new MediaPipeCategory();
    with (_inst)
    {
        // field: found, type: Bool
        self.found = bool(buffer_read(_buffer, buffer_bool));

        // field: category_index, type: Int32
        self.category_index = buffer_read(_buffer, buffer_s32);

        // field: score, type: Float64
        self.score = buffer_read(_buffer, buffer_f64);

        // field: category_name, type: String
        buffer_read(_buffer, buffer_u32);
        self.category_name = buffer_read(_buffer, buffer_string);

    }

    return _inst;
}

/**
 * @func __MediaPipeStats_encode(_inst, _buffer, _offset, _where)
 * @param {Struct.MediaPipeStats} _inst
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {String} _where
 * @ignore
 */
function __MediaPipeStats_encode(_inst, _buffer, _offset, _where = _GMFUNCTION_)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);
    with (_inst)
    {
        // field: submitted, type: Int32
        if (!is_numeric(self.submitted)) show_error($"{_where} :: self.submitted expected number", true);
        buffer_write(_buffer, buffer_s32, self.submitted);

        // field: processed, type: Int32
        if (!is_numeric(self.processed)) show_error($"{_where} :: self.processed expected number", true);
        buffer_write(_buffer, buffer_s32, self.processed);

        // field: dropped, type: Int32
        if (!is_numeric(self.dropped)) show_error($"{_where} :: self.dropped expected number", true);
        buffer_write(_buffer, buffer_s32, self.dropped);

        // field: failed, type: Int32
        if (!is_numeric(self.failed)) show_error($"{_where} :: self.failed expected number", true);
        buffer_write(_buffer, buffer_s32, self.failed);

        // field: working, type: Bool
        if (!is_bool(self.working)) show_error($"{_where} :: self.working expected bool", true);
        buffer_write(_buffer, buffer_bool, self.working);

        // field: last_ms, type: Float64
        if (!is_numeric(self.last_ms)) show_error($"{_where} :: self.last_ms expected number", true);
        buffer_write(_buffer, buffer_f64, self.last_ms);

        // field: average_ms, type: Float64
        if (!is_numeric(self.average_ms)) show_error($"{_where} :: self.average_ms expected number", true);
        buffer_write(_buffer, buffer_f64, self.average_ms);

    }
}

/**
 * @func __MediaPipeStats_decode(_buffer, _offset)
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Struct.MediaPipeStats}
 * @ignore
 */
function __MediaPipeStats_decode(_buffer, _offset)
{
    buffer_seek(_buffer, buffer_seek_start, _offset);

    var _inst = new MediaPipeStats();
    with (_inst)
    {
        // field: submitted, type: Int32
        self.submitted = buffer_read(_buffer, buffer_s32);

        // field: processed, type: Int32
        self.processed = buffer_read(_buffer, buffer_s32);

        // field: dropped, type: Int32
        self.dropped = buffer_read(_buffer, buffer_s32);

        // field: failed, type: Int32
        self.failed = buffer_read(_buffer, buffer_s32);

        // field: working, type: Bool
        self.working = bool(buffer_read(_buffer, buffer_bool));

        // field: last_ms, type: Float64
        self.last_ms = buffer_read(_buffer, buffer_f64);

        // field: average_ms, type: Float64
        self.average_ms = buffer_read(_buffer, buffer_f64);

    }

    return _inst;
}

// #####################################################################
// # Functions
// #####################################################################

// Skipping function mediapipe_get_version (no wrapper is required)


// Skipping function mediapipe_get_library_version (no wrapper is required)


// Skipping function mediapipe_get_availability (no wrapper is required)


// Skipping function mediapipe_last_error (no wrapper is required)


/**
 * @param {Real} _task_type
 * @param {String} _model_path
 * @param {Struct.MediaPipeOptions} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function mediapipe_task_create(_task_type, _model_path, _options, _callback)
{
    var __available__ = __GMMediaPipe_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMMediaPipe_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _task_type, type: Int32
    if (!is_numeric(_task_type)) show_error($"{_GMFUNCTION_} :: _task_type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _task_type);

    // param: _model_path, type: String
    if (!is_string(_model_path)) show_error($"{_GMFUNCTION_} :: _model_path expected string", true);
    buffer_write(__args_buffer__, buffer_u32, string_byte_length(_model_path));
    buffer_write(__args_buffer__, buffer_string, _model_path);

    // param: _options, type: optional<struct MediaPipeOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 1117211275) show_error($"{_GMFUNCTION_} :: _options expected MediaPipeOptions", true);
        __MediaPipeOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __mediapipe_task_create(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _task_type
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _size
 * @param {Struct.MediaPipeOptions} _options
 * @param {Function} _callback
 * @returns {Real}
 */
function mediapipe_task_create_from_buffer(_task_type, _buffer, _offset, _size, _options, _callback)
{
    var __available__ = __GMMediaPipe_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMMediaPipe_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _task_type, type: Int32
    if (!is_numeric(_task_type)) show_error($"{_GMFUNCTION_} :: _task_type expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _task_type);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMMediaPipe_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _size, type: Int32
    if (!is_numeric(_size)) show_error($"{_GMFUNCTION_} :: _size expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _size);

    // param: _options, type: optional<struct MediaPipeOptions>
    if (is_undefined(_options))
    {
        buffer_write(__args_buffer__, buffer_bool, false);
    }
    else
    {
        buffer_write(__args_buffer__, buffer_bool, true);
        if (_options.__uid != 1117211275) show_error($"{_GMFUNCTION_} :: _options expected MediaPipeOptions", true);
        __MediaPipeOptions_encode(_options, __args_buffer__, buffer_tell(__args_buffer__), _GMFUNCTION_);
    }

    // param: _callback, type: Function
    if (!is_callable(_callback)) show_error($"{_GMFUNCTION_} :: _callback expected callable type", true);
    var _callback_handle = __ext_core_function_register(_callback, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _callback_handle);

    var __return_value__ = __mediapipe_task_create_from_buffer(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _task
 * @param {Function} _listener
 * @returns {Real}
 */
function mediapipe_task_set_listener(_task, _listener)
{
    var __available__ = __GMMediaPipe_is_available();
    if (!__available__) return;

    var __dispatcher__ = __GMMediaPipe_get_dispatcher();

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _task, type: Int32
    if (!is_numeric(_task)) show_error($"{_GMFUNCTION_} :: _task expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _task);

    // param: _listener, type: Function
    if (!is_callable(_listener)) show_error($"{_GMFUNCTION_} :: _listener expected callable type", true);
    var _listener_handle = __ext_core_function_register(_listener, __dispatcher__);
    buffer_write(__args_buffer__, buffer_u64, _listener_handle);

    var __return_value__ = __mediapipe_task_set_listener(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function mediapipe_task_clear_listener (no wrapper is required)


// Skipping function mediapipe_task_destroy (no wrapper is required)


// Skipping function mediapipe_destroy_all (no wrapper is required)


// Skipping function mediapipe_task_is_valid (no wrapper is required)


// Skipping function mediapipe_task_is_ready (no wrapper is required)


/**
 * @param {Real} _task
 * @returns {Struct.MediaPipeStats}
 */
function mediapipe_task_get_stats(_task)
{
    var __available__ = __GMMediaPipe_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __mediapipe_task_get_stats(_task, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __MediaPipeStats_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

// Skipping function mediapipe_task_label_count (no wrapper is required)


// Skipping function mediapipe_task_get_label (no wrapper is required)


/**
 * @param {Real} _task
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _width
 * @param {Real} _height
 * @param {Real} _stride
 * @param {Real} _format
 * @param {Real} _rotation
 * @returns {Real}
 */
function mediapipe_detect_buffer(_task, _buffer, _offset, _width, _height, _stride, _format, _rotation)
{
    var __available__ = __GMMediaPipe_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _task, type: Int32
    if (!is_numeric(_task)) show_error($"{_GMFUNCTION_} :: _task expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _task);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMMediaPipe_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _width, type: Int32
    if (!is_numeric(_width)) show_error($"{_GMFUNCTION_} :: _width expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _width);

    // param: _height, type: Int32
    if (!is_numeric(_height)) show_error($"{_GMFUNCTION_} :: _height expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _height);

    // param: _stride, type: Int32
    if (!is_numeric(_stride)) show_error($"{_GMFUNCTION_} :: _stride expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _stride);

    // param: _format, type: Int32
    if (!is_numeric(_format)) show_error($"{_GMFUNCTION_} :: _format expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _format);

    // param: _rotation, type: Int32
    if (!is_numeric(_rotation)) show_error($"{_GMFUNCTION_} :: _rotation expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _rotation);

    var __return_value__ = __mediapipe_detect_buffer(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/**
 * @param {Real} _task
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @param {Real} _width
 * @param {Real} _height
 * @param {Real} _stride
 * @param {Real} _format
 * @param {Real} _rotation
 * @param {Real} _timestamp
 * @returns {Real}
 */
function mediapipe_submit_buffer(_task, _buffer, _offset, _width, _height, _stride, _format, _rotation, _timestamp)
{
    var __available__ = __GMMediaPipe_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _task, type: Int32
    if (!is_numeric(_task)) show_error($"{_GMFUNCTION_} :: _task expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _task);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMMediaPipe_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    // param: _width, type: Int32
    if (!is_numeric(_width)) show_error($"{_GMFUNCTION_} :: _width expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _width);

    // param: _height, type: Int32
    if (!is_numeric(_height)) show_error($"{_GMFUNCTION_} :: _height expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _height);

    // param: _stride, type: Int32
    if (!is_numeric(_stride)) show_error($"{_GMFUNCTION_} :: _stride expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _stride);

    // param: _format, type: Int32
    if (!is_numeric(_format)) show_error($"{_GMFUNCTION_} :: _format expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _format);

    // param: _rotation, type: Int32
    if (!is_numeric(_rotation)) show_error($"{_GMFUNCTION_} :: _rotation expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _rotation);

    // param: _timestamp, type: Float64
    if (!is_numeric(_timestamp)) show_error($"{_GMFUNCTION_} :: _timestamp expected number", true);
    buffer_write(__args_buffer__, buffer_f64, _timestamp);

    var __return_value__ = __mediapipe_submit_buffer(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function mediapipe_task_set_camera (no wrapper is required)


// Skipping function mediapipe_task_get_camera (no wrapper is required)


// Skipping function mediapipe_result_is_valid (no wrapper is required)


// Skipping function mediapipe_result_free (no wrapper is required)


/**
 * @param {Real} _result
 * @returns {Struct.MediaPipeResultInfo}
 */
function mediapipe_result_get_info(_result)
{
    var __available__ = __GMMediaPipe_is_available();
    if (!__available__) return;

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __mediapipe_result_get_info(_result, buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __MediaPipeResultInfo_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

// Skipping function mediapipe_result_data_count (no wrapper is required)


/**
 * @param {Real} _result
 * @param {Real} _data
 * @param {Real} _item
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Real}
 */
function mediapipe_result_read(_result, _data, _item, _buffer, _offset)
{
    var __available__ = __GMMediaPipe_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _result, type: Int32
    if (!is_numeric(_result)) show_error($"{_GMFUNCTION_} :: _result expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _result);

    // param: _data, type: Int32
    if (!is_numeric(_data)) show_error($"{_GMFUNCTION_} :: _data expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _data);

    // param: _item, type: Int32
    if (!is_numeric(_item)) show_error($"{_GMFUNCTION_} :: _item expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _item);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMMediaPipe_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    var __return_value__ = __mediapipe_result_read(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

// Skipping function mediapipe_result_category_count (no wrapper is required)


/**
 * @param {Real} _result
 * @param {Real} _kind
 * @param {Real} _item
 * @param {Real} _rank
 * @returns {Struct.MediaPipeCategory}
 */
function mediapipe_result_get_category(_result, _kind, _item, _rank)
{
    var __available__ = __GMMediaPipe_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _result, type: Int32
    if (!is_numeric(_result)) show_error($"{_GMFUNCTION_} :: _result expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _result);

    // param: _kind, type: Int32
    if (!is_numeric(_kind)) show_error($"{_GMFUNCTION_} :: _kind expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _kind);

    // param: _item, type: Int32
    if (!is_numeric(_item)) show_error($"{_GMFUNCTION_} :: _item expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _item);

    // param: _rank, type: Int32
    if (!is_numeric(_rank)) show_error($"{_GMFUNCTION_} :: _rank expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _rank);

    var __ret_buffer__ = __ext_core_get_ret_buffer();

    var __return_value__ = __mediapipe_result_get_category(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__), buffer_get_address(__ret_buffer__), buffer_get_size(__ret_buffer__));

    var __result__ = undefined;
    __result__ = __MediaPipeCategory_decode(__ret_buffer__, buffer_tell(__ret_buffer__));
    return __result__;
}

/**
 * @param {Real} _result
 * @param {Real} _mask
 * @param {Real} _format
 * @param {Id.Buffer} _buffer
 * @param {Real} _offset
 * @returns {Real}
 */
function mediapipe_result_read_mask(_result, _mask, _format, _buffer, _offset)
{
    var __available__ = __GMMediaPipe_is_available();
    if (!__available__) return;

    var __args_buffer__ = __ext_core_get_args_buffer();

    // param: _result, type: Int32
    if (!is_numeric(_result)) show_error($"{_GMFUNCTION_} :: _result expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _result);

    // param: _mask, type: Int32
    if (!is_numeric(_mask)) show_error($"{_GMFUNCTION_} :: _mask expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _mask);

    // param: _format, type: Int32
    if (!is_numeric(_format)) show_error($"{_GMFUNCTION_} :: _format expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _format);

    // param: _buffer, type: Buffer
    if (!buffer_exists(_buffer)) show_error($"{_GMFUNCTION_} :: _buffer expected Id.Buffer", true);
    __GMMediaPipe_queue_buffer(buffer_get_address(_buffer), buffer_get_size(_buffer));

    // param: _offset, type: Int32
    if (!is_numeric(_offset)) show_error($"{_GMFUNCTION_} :: _offset expected number", true);
    buffer_write(__args_buffer__, buffer_s32, _offset);

    var __return_value__ = __mediapipe_result_read_mask(buffer_get_address(__args_buffer__), buffer_tell(__args_buffer__));

    return __return_value__;
}

/// @ignore
function __GMMediaPipe_get_decoders()
{
    static __decoders__ = [
        __MediaPipeOptions_decode,
        __MediaPipeTaskInfo_decode,
        __MediaPipeResultInfo_decode,
        __MediaPipeCategory_decode,
        __MediaPipeStats_decode
    ];
    return __decoders__;
}
/// @ignore
function __GMMediaPipe_get_dispatcher()
{
    static __dispatcher__ = new __GMNativeFunctionDispatcher(__GMMediaPipe_invocation_handler, __GMMediaPipe_get_decoders());
    return __dispatcher__;
}
/// @ignore
function __GMMediaPipe_is_available()
{
    static __available__ = extension_exists("GMMediaPipe");
    return __available__;
}
// #####################################################################
// # Exports
// #####################################################################

#export MediaPipeStatus, MediaPipeTask, MediaPipeMode, MediaPipeDelegate, MediaPipeFormat, MediaPipeData, MediaPipeCategoryKind, MediaPipeMaskFormat, MediaPipeOptions, MediaPipeTaskInfo, MediaPipeResultInfo, MediaPipeCategory, MediaPipeStats, mediapipe_task_create, mediapipe_task_create_from_buffer, mediapipe_task_set_listener, mediapipe_task_get_stats, mediapipe_detect_buffer, mediapipe_submit_buffer, mediapipe_result_get_info, mediapipe_result_read, mediapipe_result_get_category, mediapipe_result_read_mask
