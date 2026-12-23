// GMMediaPipe demo: the self-test. MpChecks runs its steps one after another over many frames (models load and Live
// results arrive later). Every check logs "PASS name" or "FAIL name: detail". The pictures are sprites of the project:
// spr_mp_thumb (a woman, thumb up), spr_mp_yoga (a body), spr_mp_dogs (a man and two dogs).

function MpChecks() constructor
{
    web = os_browser != browser_not_a_browser;
    tasks = {};
    infos = {};
    waiting = 0;
    step = 0;
    frames = 0;
    done = false;
    live = [];
    bad_callbacks = [];
    base = undefined;
    camera_results = [];
    live_camera = new MpLiveCamera();
    if (global.mp_live_only) step = 20;

    static load = function(_key, _type, _file, _options = undefined)
    {
        waiting++;
        var _me = self;  // inside { } self would be the new struct
        var _ctx = { owner: _me, key: _key };
        var _t = mediapipe_task_create(_type, MP_MODELS + _file, _options, method(_ctx, function(_i)
        {
            owner.waiting--;
            variable_struct_set(owner.infos, key, _i);
        }));
        variable_struct_set(tasks, _key, _t);
        mp_check("create " + _key, _t > 0, string(_t) + " " + mediapipe_last_error());
        return _t;
    }

    /// A creation that has to fail in its callback, with this status
    static load_bad = function(_name, _task, _ctx)
    {
        _ctx.name = _name;
        if (mp_check(_name + ": accepted", _task > 0, string(_task) + " " + mediapipe_last_error())) array_push(bad_callbacks, _ctx);
    }

    static bad_context = function(_want)
    {
        return { name: "", want: _want, calls: 0, status: 0, text: "" };
    }

    static update = function()
    {
        if (done) return;
        frames++;
        if (frames > 1800 && step != 20)
        {
            mp_check("step " + string(step) + " finished in time", false, "waiting=" + string(waiting));
            done = true;
            return;
        }
        switch (step)
        {
            case 0: check_library(); check_arguments(); load_all(); __next(); break;
            case 1:
                if (waiting > 0) break;
                check_loaded();
                __next();
                break;
            // one task per frame: each of these blocks while it analyses
            case 2: check_hand(); __next(); break;
            case 3: check_gesture(); __next(); break;
            case 4: check_pose(); __next(); break;
            case 5: check_face(); __next(); break;
            case 6: check_detectors(); __next(); break;
            case 7: check_segmenter(); __next(); break;
            case 8: check_rotation(); __next(); break;
            case 9: check_formats(); __next(); break;
            case 10: check_results(); mp_check_body_pictures(tasks); __next(); break;
            case 11: start_live(); __next(); break;
            case 12: if (update_live()) __next(); break;
            case 13: start_bad_models(); __next(); break;
            case 14: if (update_bad_models()) __next(); break;
            case 15: check_destroy(); __next(); break;
            // made-up players for the trackers of GMMediaPipe_Tools
            case 16: mp_check_face_actions(); __next(); break;
            case 17: mp_check_gaze(); __next(); break;
            case 18: mp_check_walker(); __next(); break;
            case 19: if (update_camera()) __next(); break;
            // a person in front of the phone's real camera (only on phones)
            case 20: if (live_camera.update()) __next(); break;
            default: done = true; break;
        }
    }

    static __next = function()
    {
        step++;
        frames = 0;
    }

    static check_library = function()
    {
        mp_check_eq("extension version", mediapipe_get_version(), "1.0.0");
        mp_check_eq("availability", mediapipe_get_availability(), MediaPipeStatus.Ok);
        mp_check_eq("library version", mediapipe_get_library_version(), "0.10.33");
        mp_log("info " + mediapipe_last_error());
        // the byte order of buffer_get_surface is what MediaPipeFormat.Rgba8 promises
        var _s = surface_create(8, 8);
        surface_set_target(_s);
        draw_clear_alpha(make_colour_rgb(250, 120, 10), 1);
        surface_reset_target();
        var _b = buffer_create(8 * 8 * 4, buffer_fixed, 1);
        buffer_get_surface(_b, _s, 0);
        mp_check("surface bytes are R, G, B, A", buffer_peek(_b, 0, buffer_u8) > 240 && buffer_peek(_b, 2, buffer_u8) < 20,
                 string(buffer_peek(_b, 0, buffer_u8)) + " " + string(buffer_peek(_b, 1, buffer_u8)) + " " + string(buffer_peek(_b, 2, buffer_u8)));
        buffer_delete(_b);
        surface_free(_s);
    }

    static check_arguments = function()
    {
        var _none = function(_i) { mp_check("no callback after a refused create", false, _i.error_message); };
        mp_check_eq("unknown task type", mediapipe_task_create(99, "x", undefined, _none), MediaPipeStatus.InvalidArgument);
        mp_check("last error has a text", mediapipe_last_error() != "");
        mp_check_eq("empty path", mediapipe_task_create(MediaPipeTask.HandLandmarker, "", undefined, _none), MediaPipeStatus.InvalidArgument);
        var _o = new MediaPipeOptions();
        _o.min_detection_confidence = 2;
        mp_check_eq("confidence over 1", mediapipe_task_create(MediaPipeTask.HandLandmarker, "x", _o, _none), MediaPipeStatus.InvalidArgument);
        _o = new MediaPipeOptions();
        _o.max_results = 0;
        mp_check_eq("max_results 0", mediapipe_task_create(MediaPipeTask.HandLandmarker, "x", _o, _none), MediaPipeStatus.InvalidArgument);
        _o = new MediaPipeOptions();
        _o.allow = "dog";
        _o.deny = "cat";
        mp_check_eq("allow and deny", mediapipe_task_create(MediaPipeTask.ObjectDetector, "x", _o, _none), MediaPipeStatus.InvalidArgument);
        _o = new MediaPipeOptions();
        _o.confidence_masks = false;
        mp_check_eq("segmenter without output", mediapipe_task_create(MediaPipeTask.ImageSegmenter, "x", _o, _none), MediaPipeStatus.InvalidArgument);
        mp_check_eq("destroy of nothing", mediapipe_task_destroy(123456), MediaPipeStatus.InvalidHandle);
        mp_check_eq("is_valid of nothing", mediapipe_task_is_valid(123456), false);
        mp_check_eq("result_is_valid of nothing", mediapipe_result_is_valid(123456), false);
        mp_check_eq("result info of nothing", mediapipe_result_get_info(123456).status, MediaPipeStatus.InvalidHandle);
    }

    static load_all = function()
    {
        load("hand", MediaPipeTask.HandLandmarker, "hand_landmarker.task");
        load("gesture", MediaPipeTask.GestureRecognizer, "gesture_recognizer.task");
        var _o = new MediaPipeOptions();
        _o.pose_masks = true;
        load("pose", MediaPipeTask.PoseLandmarker, "pose_landmarker_lite.task", _o);
        _o = new MediaPipeOptions();
        _o.blendshapes = true;
        _o.transforms = true;
        load("face", MediaPipeTask.FaceLandmarker, "face_landmarker.task", _o);
        _o = new MediaPipeOptions();
        _o.max_results = 4;
        load("face_box", MediaPipeTask.FaceDetector, "blaze_face_short_range.tflite", _o);
        _o = new MediaPipeOptions();
        _o.min_detection_confidence = 0.3;
        load("object", MediaPipeTask.ObjectDetector, "efficientdet_lite2_int8.tflite", _o);
        _o = new MediaPipeOptions();
        _o.allow = "dog";
        load("only_dogs", MediaPipeTask.ObjectDetector, "efficientdet_lite2_int8.tflite", _o);
        _o = new MediaPipeOptions();
        _o.category_mask = true;
        load("segment", MediaPipeTask.ImageSegmenter, "selfie_segmenter.tflite", _o);
    }

    static check_loaded = function()
    {
        var _names = variable_struct_get_names(tasks);
        array_sort(_names, true);
        for (var _i = 0; _i < array_length(_names); _i++)
        {
            var _info = variable_struct_get(infos, _names[_i]);
            if (_names[_i] == "segment" && no_segmenter(_info)) continue;
            mp_check("loaded " + _names[_i], _info.success && _info.task == variable_struct_get(tasks, _names[_i]) && mediapipe_task_is_ready(_info.task),
                     string(_info.status) + " " + _info.error_message);
            mp_log("info " + _names[_i] + " loaded in " + string(round(_info.load_ms)) + " ms");
        }
    }

    /// Old Android devices (OpenGL ES 3.0) have no image segmenter: it has to say so, and its checks are skipped
    static no_segmenter = function(_info)
    {
        if (os_type != os_android || web || _info.status != MediaPipeStatus.NotSupported) return false;
        mp_check("the segmenter says why it can't run", string_pos("OpenGL ES 3.1", _info.error_message) > 0, _info.error_message);
        mp_log("SKIP segmenter: " + _info.error_message);
        return true;
    }

    /// Analyses a sprite; checks the number of items. Returns the result handle
    static detect = function(_key, _sprite, _min, _max)
    {
        var _r = mediapipe_detect_sprite(variable_struct_get(tasks, _key), _sprite);
        if (!mp_check(_key + " detect", _r > 0, string(_r) + " " + mediapipe_last_error())) return 0;
        var _info = mediapipe_result_get_info(_r);
        mp_check(_key + " items", _info.item_count >= _min && _info.item_count <= _max, string(_info.item_count));
        mp_log("info " + _key + " took " + string(round(_info.inference_ms)) + " ms");
        return _r;
    }

    static in_range = function(_points, _low, _high)
    {
        for (var _i = 0; _i < array_length(_points); _i += MEDIAPIPE_LANDMARK_SIZE)
            if (_points[_i] < _low || _points[_i] > _high || _points[_i + 1] < _low || _points[_i + 1] > _high) return false;
        return array_length(_points) > 0;
    }

    static check_hand = function()
    {
        var _r = detect("hand", spr_mp_thumb, 1, 1);
        if (_r <= 0) return;
        var _info = mediapipe_result_get_info(_r);
        mp_check_eq("hand landmark count", _info.landmark_count, 21);
        mp_check_eq("hand picture size", string(_info.image_width) + "x" + string(_info.image_height), "640x480");
        var _p = mediapipe_result_array(_r, MediaPipeData.Landmarks);
        mp_check_eq("hand floats", array_length(_p), 105);
        mp_check("hand landmarks inside the picture", in_range(_p, 0, 1));
        mp_check("hand landmarks count as visible", _p[3] == 1 && _p[4] == 1 && _p[103] == 1 && _p[104] == 1, string(_p[3]) + " " + string(_p[4]));
        // the thumb points up: its tip is the highest point
        var _tip = _p[MEDIAPIPE_HAND_THUMB_TIP * 5 + 1], _high = true;
        for (var _i = 0; _i < 21; _i++) if (_i != MEDIAPIPE_HAND_THUMB_TIP && _p[_i * 5 + 1] < _tip) _high = false;
        mp_check("thumb tip is the highest landmark", _high, string(_tip));
        base = _p;
        var _w = mediapipe_result_array(_r, MediaPipeData.WorldLandmarks);
        mp_check_eq("hand world floats", array_length(_w), 105);
        var _size = point_distance_3d(_w[0], _w[1], _w[2], _w[45], _w[46], _w[47]);  // wrist to middle knuckle
        mp_check("hand size in metres", _size > 0.05 && _size < 0.15, string(_size));
        var _c = mediapipe_result_get_category(_r, MediaPipeCategoryKind.Handedness, 0, 0);
        mp_check("it is her right hand", _c.found && _c.category_name == "Right" && _c.score > 0.5, _c.category_name + " " + string(_c.score));
        mp_log("info handedness " + _c.category_name + " " + string(_c.score));
        mp_check_eq("no gesture from the hand landmarker", mediapipe_result_category_count(_r, MediaPipeCategoryKind.Gesture, 0), 0);
        mp_check_eq("no blendshapes from a hand", mediapipe_result_data_count(_r, MediaPipeData.Blendshapes, 0), MediaPipeStatus.NoData);
        mp_check_eq("nothing in a picture without hands", mediapipe_result_get_info(mediapipe_detect_sprite(tasks.hand, spr_mp_dogs, 0, 200)).success, true);
    }

    static check_gesture = function()
    {
        var _r = detect("gesture", spr_mp_thumb, 1, 1);
        if (_r <= 0) return;
        var _c = mediapipe_result_get_category(_r, MediaPipeCategoryKind.Gesture, 0, 0);
        mp_check_eq("gesture name", _c.category_name, "Thumb_Up");
        mp_check("gesture score", _c.score > 0.5 && _c.score <= 1, string(_c.score));
        var _p = mediapipe_result_array(_r, MediaPipeData.Landmarks);
        mp_check_near("gesture landmarks agree with the hand landmarker", _p[MEDIAPIPE_HAND_THUMB_TIP * 5], base[MEDIAPIPE_HAND_THUMB_TIP * 5], 0.03);
        mp_check_eq("no such category", mediapipe_result_get_category(_r, MediaPipeCategoryKind.Gesture, 0, 50).found, false);
    }

    static check_pose = function()
    {
        var _r = detect("pose", spr_mp_yoga, 1, 1);
        if (_r <= 0) return;
        var _info = mediapipe_result_get_info(_r);
        mp_check_eq("pose landmark count", _info.landmark_count, 33);
        var _p = mediapipe_result_array(_r, MediaPipeData.Landmarks);
        mp_check("pose landmarks inside the picture", in_range(_p, -0.1, 1.1));
        var _nose = _p[MEDIAPIPE_POSE_NOSE * 5 + 1], _hip = _p[MEDIAPIPE_POSE_LEFT_HIP * 5 + 1], _ankle = max(_p[MEDIAPIPE_POSE_LEFT_ANKLE * 5 + 1], _p[MEDIAPIPE_POSE_RIGHT_ANKLE * 5 + 1]);
        mp_check("nose over hips over feet", _nose < _hip && _hip < _ankle, string(_nose) + " " + string(_hip) + " " + string(_ankle));
        mp_check("pose visibility", _p[MEDIAPIPE_POSE_NOSE * 5 + 3] > 0.8, string(_p[3]));
        mp_check_eq("pose world floats", array_length(mediapipe_result_array(_r, MediaPipeData.WorldLandmarks)), 165);
        mp_check_eq("pose mask count", _info.mask_count, 1);
        var _hx = (_p[MEDIAPIPE_POSE_LEFT_HIP * 5] + _p[MEDIAPIPE_POSE_RIGHT_HIP * 5]) / 2;
        mp_check("pose mask: body", mask_at(_r, 0, _hx, _hip) > 0.5, string(mask_at(_r, 0, _hx, _hip)));
        mp_check("pose mask: corner", mask_at(_r, 0, 0.03, 0.03) < 0.3, string(mask_at(_r, 0, 0.03, 0.03)));
    }

    /// The value (0..1) of a mask at a place (0..1)
    static mask_at = function(_result, _mask, _x, _y)
    {
        var _i = mediapipe_result_get_info(_result);
        var _bytes = _i.mask_width * _i.mask_height * 4;
        if (_bytes <= 0) return -1;
        var _b = buffer_create(_bytes, buffer_fixed, 1), _v = -1;
        if (mediapipe_result_read_mask(_result, _mask, MediaPipeMaskFormat.Float32, _b, 0) == _bytes)
            _v = buffer_peek(_b, (floor(_y * _i.mask_height) * _i.mask_width + floor(_x * _i.mask_width)) * 4, buffer_f32);
        buffer_delete(_b);
        return _v;
    }

    static check_face = function()
    {
        var _r = detect("face", spr_mp_thumb, 1, 1);
        if (_r <= 0) return;
        mp_check_eq("face landmark count", mediapipe_result_get_info(_r).landmark_count, 478);
        var _v = mediapipe_result_array(_r, MediaPipeData.Landmarks);
        mp_check("face landmarks count as visible", _v[3] == 1 && _v[4] == 1, string(_v[3]) + " " + string(_v[4]));
        var _p = mediapipe_result_array(_r, MediaPipeData.Landmarks);
        mp_check_eq("face floats", array_length(_p), 2390);
        mp_check("face landmarks inside the picture", in_range(_p, 0, 1));
        mp_check("forehead over nose over chin", _p[MEDIAPIPE_FACE_FOREHEAD * 5 + 1] < _p[MEDIAPIPE_FACE_NOSE_TIP * 5 + 1]
                 && _p[MEDIAPIPE_FACE_NOSE_TIP * 5 + 1] < _p[MEDIAPIPE_FACE_CHIN * 5 + 1]);
        var _b = mediapipe_result_array(_r, MediaPipeData.Blendshapes), _ok = array_length(_b) == 52;
        for (var _i = 0; _i < array_length(_b); _i++) if (_b[_i] < 0 || _b[_i] > 1) _ok = false;
        mp_check("52 blendshapes from 0 to 1", _ok, string(array_length(_b)));
        mp_check_eq("first blendshape", mediapipe_result_get_category(_r, MediaPipeCategoryKind.Blendshape, 0, 0).category_name, "_neutral");
        mp_check_eq("blendshape 25", mediapipe_result_get_category(_r, MediaPipeCategoryKind.Blendshape, 0, 25).category_name, "jawOpen");
        var _m = mediapipe_result_array(_r, MediaPipeData.Transform);
        if (mp_check_eq("head matrix floats", array_length(_m), 16))
        {
            mp_check("head matrix layout", abs(_m[15] - 1) < 0.001 && abs(_m[3]) < 0.001 && abs(_m[7]) < 0.001 && abs(_m[11]) < 0.001, string(_m));
            mp_check("head is in front of the camera", _m[14] < -10 && _m[14] > -300, string(_m[12]) + " " + string(_m[13]) + " " + string(_m[14]));
        }
        mp_check_eq("no world landmarks for a face", mediapipe_result_data_count(_r, MediaPipeData.WorldLandmarks, 0), MediaPipeStatus.NoData);
    }

    static check_detectors = function()
    {
        var _r = detect("face_box", spr_mp_thumb, 1, 1);
        if (_r > 0)
        {
            var _b = mediapipe_result_array(_r, MediaPipeData.Box);
            mp_check_eq("face box floats", array_length(_b), 5);
            mp_check("face box", _b[0] > 0 && _b[1] > 0 && _b[2] > 0.05 && _b[0] + _b[2] < 1 && _b[1] + _b[3] < 1 && _b[4] > 0.5, string(_b));
            var _k = mediapipe_result_array(_r, MediaPipeData.Keypoints);
            mp_check_eq("face keypoint floats", array_length(_k), 12);
            // 0 and 1 are the eyes, 3 is the mouth
            mp_check("eyes inside the box, over the mouth", _k[0] > _b[0] && _k[0] < _b[0] + _b[2] && _k[1] < _k[7] && _k[3] < _k[7], string(_k));
        }
        _r = detect("object", spr_mp_dogs, 2, 5);
        if (_r > 0)
        {
            var _dogs = 0, _n = mediapipe_result_get_info(_r).item_count;
            for (var _i = 0; _i < _n; _i++)
            {
                var _c = mediapipe_result_get_category(_r, MediaPipeCategoryKind.Object, _i, 0);
                mp_log("info object " + _c.category_name + " " + string(_c.score));
                if (_c.category_name == "dog") _dogs++;
            }
            mp_check_eq("two dogs", _dogs, 2);
        }
        _r = detect("only_dogs", spr_mp_dogs, 1, 3);
        if (_r > 0) mp_check_eq("allow list", mediapipe_result_get_category(_r, MediaPipeCategoryKind.Object, 0, 0).category_name, "dog");
    }

    static check_segmenter = function()
    {
        if (!mediapipe_task_is_ready(tasks.segment)) return;  // reported by check_loaded
        var _r = detect("segment", spr_mp_thumb, 0, 0);
        if (_r <= 0) return;
        var _info = mediapipe_result_get_info(_r);
        mp_log("info masks " + string(_info.mask_count) + ", " + string(_info.mask_width) + " x " + string(_info.mask_height) + ", labels " + string(mediapipe_task_label_count(tasks.segment)));
        mp_check("mask count", _info.mask_count >= 1, string(_info.mask_count));
        mp_check("mask size", _info.mask_width > 0 && _info.mask_height > 0);
        mp_check_eq("category mask", _info.has_category_mask, true);
        // the face is the person, the corner is the background
        var _f = mediapipe_result_array(mediapipe_detect_sprite(tasks.face_box, spr_mp_thumb), MediaPipeData.Box);
        var _fx = _f[0] + _f[2] / 2, _fy = _f[1] + _f[3] / 2, _last = _info.mask_count - 1;
        mp_check("mask: face", mask_at(_r, _last, _fx, _fy) > 0.8, string(mask_at(_r, _last, _fx, _fy)));
        mp_check("mask: corner", mask_at(_r, _last, 0.03, 0.03) < 0.3, string(mask_at(_r, _last, 0.03, 0.03)));
        mp_check_eq("category mask: face", mask_at(_r, -1, _fx, _fy), 1);
        mp_check_eq("category mask: corner", mask_at(_r, -1, 0.03, 0.03), 0);
        var _s = mediapipe_result_mask_surface(_r, _last);
        mp_check("mask surface", surface_exists(_s) && surface_get_width(_s) == _info.mask_width);
        if (surface_exists(_s))
        {
            var _b = buffer_create(_info.mask_width * _info.mask_height * 4, buffer_fixed, 1);
            buffer_get_surface(_b, _s, 0);
            var _a = buffer_peek(_b, (floor(_fy * _info.mask_height) * _info.mask_width + floor(_fx * _info.mask_width)) * 4 + 3, buffer_u8);
            mp_check("mask surface alpha", _a > 200, string(_a));
            buffer_delete(_b);
            surface_free(_s);
        }
        var _small = buffer_create(16, buffer_fixed, 1);
        mp_check_eq("mask into a small buffer", mediapipe_result_read_mask(_r, 0, MediaPipeMaskFormat.Gray8, _small, 0), MediaPipeStatus.BufferTooSmall);
        mp_check_eq("mask out of range", mediapipe_result_read_mask(_r, 99, MediaPipeMaskFormat.Gray8, _small, 0), MediaPipeStatus.OutOfRange);
        mp_check_eq("bad mask format", mediapipe_result_read_mask(_r, 0, 99, _small, 0), MediaPipeStatus.InvalidArgument);
        buffer_delete(_small);
    }

    /// A sprite drawn at this size into a new surface, turned by _angle (counter-clockwise, 0 / 90 / 180 / 270)
    static picture = function(_w, _h, _angle, _sprite = spr_mp_thumb)
    {
        var _side = _angle mod 180 != 0;
        var _sw = _side ? _h : _w, _sh = _side ? _w : _h;
        var _s = surface_create(_sw, _sh);
        surface_set_target(_s);
        draw_clear_alpha(c_black, 1);
        var _scale = _w / sprite_get_width(_sprite);
        var _x = 0, _y = 0;
        if (_angle == 90) _y = _sh;
        else if (_angle == 180) { _x = _sw; _y = _sh; }
        else if (_angle == 270) _x = _sw;
        draw_sprite_ext(_sprite, 0, _x, _y, _scale, _scale, _angle, c_white, 1);
        surface_reset_target();
        return _s;
    }

    static check_rotation = function()
    {
        if (base == undefined) return;
        // a picture that lies on its side: rotation says how far to turn it clockwise, and the results belong to the
        // picture as given. mediapipe_orient turns them upright, so they must match the upright picture's.
        // a sideways body: MediaPipe's own rotation option finds hardly any
        for (var _w = 300; _w <= 460; _w += 40)
        {
            for (var _a = 90; _a < 360; _a += 90)
            {
                var _side = picture(_w, _w * 1.5, _a, spr_mp_yoga);
                mp_check_eq("body " + string(_w) + " wide, rotation " + string(_a), mediapipe_result_get_info(mediapipe_detect_surface(tasks.pose, _side, _a)).item_count, 1);
                surface_free(_side);
            }
        }
        for (var _angle = 90; _angle <= 270; _angle += 90)
        {
            var _s = picture(640, 480, _angle);
            var _r = mediapipe_detect_surface(tasks.hand, _s, _angle);
            surface_free(_s);
            var _name = "rotation " + string(_angle);
            if (!mp_check(_name + " finds the hand", _r > 0 && mediapipe_result_get_info(_r).item_count == 1, string(_r) + " " + mediapipe_last_error())) continue;
            mp_check_eq(_name + " in the info", mediapipe_result_get_info(_r).rotation, _angle);
            var _p = mediapipe_orient(mediapipe_result_array(_r, MediaPipeData.Landmarks), _angle, false);
            var _t = MEDIAPIPE_HAND_THUMB_TIP * 5;
            mp_check(_name + " lands on the same place", point_distance(_p[_t], _p[_t + 1], base[_t], base[_t + 1]) < 0.06,
                     string(_p[_t]) + "," + string(_p[_t + 1]) + " instead of " + string(base[_t]) + "," + string(base[_t + 1]));
            _s = picture(640, 480, _angle);
            _r = mediapipe_detect_surface(tasks.face_box, _s, _angle);
            var _seg = mediapipe_detect_surface(tasks.segment, _s, _angle);
            surface_free(_s);
            if (mp_check(_name + " finds the face", mediapipe_result_get_info(_r).item_count == 1))
            {
                var _b = mediapipe_result_array(_r, MediaPipeData.Box);
                var _cx = _b[0] + _b[2] / 2, _cy = _b[1] + _b[3] / 2;
                // the mask and the box are in the same picture
                if (mediapipe_task_is_ready(tasks.segment))
                {
                    var _last = mediapipe_result_get_info(_seg).mask_count - 1;
                    mp_check(_name + " mask fits the box", mask_at(_seg, _last, _cx, _cy) > 0.7, string(_cx) + "," + string(_cy) + " " + string(mask_at(_seg, _last, _cx, _cy)));
                }
            }
            _s = picture(426, 639, _angle, spr_mp_yoga);
            _r = mediapipe_detect_surface(tasks.pose, _s, _angle);
            surface_free(_s);
            if (mp_check(_name + " finds the body", mediapipe_result_get_info(_r).item_count == 1, mediapipe_last_error()))
            {
                var _body = mediapipe_result_array(_r, MediaPipeData.Landmarks), _hip = MEDIAPIPE_POSE_LEFT_HIP * 5;
                mp_check(_name + " pose mask fits the hips", mask_at(_r, 0, _body[_hip], _body[_hip + 1]) > 0.5 || mask_at(_r, 0, _body[_hip + 5], _body[_hip + 6]) > 0.5,
                         string(mask_at(_r, 0, _body[_hip], _body[_hip + 1])));
            }
        }
        var _s2 = picture(320, 240, 0);
        mp_check_eq("rotation 45", mediapipe_detect_surface(tasks.hand, _s2, 45), MediaPipeStatus.InvalidArgument);
        surface_free(_s2);
    }

    static check_formats = function()
    {
        if (base == undefined) return;
        var _w = 320, _h = 240, _n = _w * _h;
        var _s = picture(_w, _h, 0);
        var _src = buffer_create(_n * 4, buffer_fixed, 1);
        buffer_get_surface(_src, _s, 0);
        surface_free(_s);
        // RGB with 8 bytes of padding per row after a header of 16; BGRA; luma and chroma planes
        var _pad = _w * 3 + 8;
        var _rgb = buffer_create(16 + _pad * _h, buffer_fixed, 1), _bgra = buffer_create(_n * 4, buffer_fixed, 1);
        var _nv12 = buffer_create(_n * 3 / 2, buffer_fixed, 1), _nv21 = buffer_create(_n * 3 / 2, buffer_fixed, 1);
        var _i420 = buffer_create(_n * 3 / 2, buffer_fixed, 1), _yuy2 = buffer_create(_n * 2, buffer_fixed, 1), _gray = buffer_create(_n, buffer_fixed, 1);
        for (var _y = 0; _y < _h; _y++)
        {
            for (var _x = 0; _x < _w; _x++)
            {
                var _i = _y * _w + _x, _v = buffer_peek(_src, _i * 4, buffer_u32);
                var _r = _v & 255, _g = (_v >> 8) & 255, _b = (_v >> 16) & 255;
                var _o = 16 + _y * _pad + _x * 3;
                buffer_poke(_rgb, _o, buffer_u8, _r);
                buffer_poke(_rgb, _o + 1, buffer_u8, _g);
                buffer_poke(_rgb, _o + 2, buffer_u8, _b);
                buffer_poke(_bgra, _i * 4, buffer_u8, _b);
                buffer_poke(_bgra, _i * 4 + 1, buffer_u8, _g);
                buffer_poke(_bgra, _i * 4 + 2, buffer_u8, _r);
                var _l = clamp(round(16 + 0.257 * _r + 0.504 * _g + 0.098 * _b), 0, 255);
                buffer_poke(_nv12, _i, buffer_u8, _l);
                buffer_poke(_nv21, _i, buffer_u8, _l);
                buffer_poke(_i420, _i, buffer_u8, _l);
                buffer_poke(_gray, _i, buffer_u8, _l);
                buffer_poke(_yuy2, _i * 2, buffer_u8, _l);
                if (_x mod 2 == 0)
                {
                    var _u = clamp(round(128 - 0.148 * _r - 0.291 * _g + 0.439 * _b), 0, 255);
                    var _c = clamp(round(128 + 0.439 * _r - 0.368 * _g - 0.071 * _b), 0, 255);
                    buffer_poke(_yuy2, _i * 2 + 1, buffer_u8, _u);
                    buffer_poke(_yuy2, _i * 2 + 3, buffer_u8, _c);
                    if (_y mod 2 == 0)
                    {
                        var _q = _n + (_y div 2) * _w + _x, _k = (_y div 2) * (_w div 2) + (_x div 2);
                        buffer_poke(_nv12, _q, buffer_u8, _u);
                        buffer_poke(_nv12, _q + 1, buffer_u8, _c);
                        buffer_poke(_nv21, _q, buffer_u8, _c);
                        buffer_poke(_nv21, _q + 1, buffer_u8, _u);
                        buffer_poke(_i420, _n + _k, buffer_u8, _u);
                        buffer_poke(_i420, _n + _n div 4 + _k, buffer_u8, _c);
                    }
                }
            }
        }
        var _list = [["RGBA8", MediaPipeFormat.Rgba8, _src, 0, 0], ["RGB8 with stride and offset", MediaPipeFormat.Rgb8, _rgb, 16, _pad], ["BGRA8", MediaPipeFormat.Bgra8, _bgra, 0, 0],
                     ["NV12", MediaPipeFormat.Nv12, _nv12, 0, 0], ["NV21", MediaPipeFormat.Nv21, _nv21, 0, 0], ["I420", MediaPipeFormat.I420, _i420, 0, _w],
                     ["YUY2", MediaPipeFormat.Yuy2, _yuy2, 0, 0], ["Gray8", MediaPipeFormat.Gray8, _gray, 0, 0]];
        var _t = MEDIAPIPE_HAND_THUMB_TIP * 5;
        for (var _f = 0; _f < array_length(_list); _f++)
        {
            var _e = _list[_f];
            var _res = mediapipe_detect_buffer(tasks.hand, _e[2], _e[3], _w, _h, _e[4], _e[1], 0);
            var _p = mediapipe_result_array(_res, MediaPipeData.Landmarks);
            mp_check("format " + _e[0], array_length(_p) == 105 && point_distance(_p[_t], _p[_t + 1], base[_t], base[_t + 1]) < 0.06,
                     string(_res) + " " + mediapipe_last_error() + (array_length(_p) > _t ? " " + string(_p[_t]) + "," + string(_p[_t + 1]) : ""));
        }
        mp_check_eq("buffer too small", mediapipe_detect_buffer(tasks.hand, _gray, 0, _w, _h, 0, MediaPipeFormat.Rgba8, 0), MediaPipeStatus.BufferTooSmall);
        mp_check_eq("offset past the end", mediapipe_detect_buffer(tasks.hand, _gray, _n * 2, _w, _h, 0, MediaPipeFormat.Gray8, 0), MediaPipeStatus.BufferTooSmall);
        mp_check_eq("stride too small", mediapipe_detect_buffer(tasks.hand, _src, 0, _w, _h, _w, MediaPipeFormat.Rgba8, 0), MediaPipeStatus.InvalidArgument);
        mp_check_eq("size 0", mediapipe_detect_buffer(tasks.hand, _src, 0, 0, _h, 0, MediaPipeFormat.Rgba8, 0), MediaPipeStatus.InvalidArgument);
        mp_check_eq("unknown format", mediapipe_detect_buffer(tasks.hand, _src, 0, _w, _h, 0, 99, 0), MediaPipeStatus.InvalidArgument);
        mp_check_eq("submit to an Image task", mediapipe_submit_buffer(tasks.hand, _src, 0, _w, _h, 0, MediaPipeFormat.Rgba8, 0, 0), MediaPipeStatus.WrongMode);
        for (var _d = 0; _d < array_length(_list); _d++) buffer_delete(_list[_d][2]);
    }

    static check_results = function()
    {
        // a task keeps its newest 8 results
        var _r = [];
        for (var _i = 0; _i < 10; _i++) array_push(_r, mediapipe_detect_sprite(tasks.face_box, spr_mp_thumb, 0, 160));
        mp_check_eq("the oldest results are gone", mediapipe_result_is_valid(_r[1]), false);
        mp_check_eq("the newest 8 are kept", mediapipe_result_is_valid(_r[2]) && mediapipe_result_is_valid(_r[9]), true);
        mp_check_eq("free a result", mediapipe_result_free(_r[9]), MediaPipeStatus.Ok);
        mp_check_eq("free it twice", mediapipe_result_free(_r[9]), MediaPipeStatus.InvalidHandle);
        var _b = buffer_create(8, buffer_fixed, 1);
        mp_check_eq("read into a small buffer", mediapipe_result_read(_r[8], MediaPipeData.Box, 0, _b, 0), MediaPipeStatus.BufferTooSmall);
        mp_check_eq("item out of range", mediapipe_result_read(_r[8], MediaPipeData.Box, 7, _b, 0), MediaPipeStatus.OutOfRange);
        mp_check_eq("unknown data", mediapipe_result_data_count(_r[8], 99, 0), MediaPipeStatus.InvalidArgument);
        buffer_delete(_b);
        var _st = mediapipe_task_get_stats(tasks.face_box);
        mp_check("stats", _st.processed >= 10 && _st.processed == _st.submitted && _st.failed == 0 && _st.average_ms > 0, json_stringify(_st));
        mp_log("info face detector average " + string(_st.average_ms) + " ms");
    }

    static start_live = function()
    {
        var _o = new MediaPipeOptions();
        _o.mode = MediaPipeMode.Live;
        load("live", MediaPipeTask.GestureRecognizer, "gesture_recognizer.task", _o);
        live_sent = 0;
        live_burst = false;
        mp_check_eq("listener on an Image task", mediapipe_task_set_listener(tasks.hand, function() {}), MediaPipeStatus.WrongMode);
    }

    static update_live = function()
    {
        if (waiting > 0) return false;
        var _t = tasks.live;
        if (live_sent == 0)
        {
            mp_check_eq("live loaded", infos.live.success, true);
            mp_check_eq("set_listener", mediapipe_task_set_listener(_t, method(self, function(_i) { array_push(live, _i); })), MediaPipeStatus.Ok);
            mp_check_eq("detect on a Live task", mediapipe_detect_sprite(_t, spr_mp_thumb), MediaPipeStatus.WrongMode);
            mp_check_eq("camera without GMCamera or without that camera", mediapipe_task_set_camera(_t, 4321), MediaPipeStatus.CameraNotFound);
        }
        if (live_sent < 12)
        {
            // frame by frame: the next one when the last one is done
            if (mediapipe_task_get_stats(_t).working || array_length(live) < live_sent) return false;
            var _s = picture(640, 480, 0);
            if (mediapipe_submit_surface(_t, _s, 1000 + live_sent * 33) == MediaPipeStatus.Ok) live_sent++;
            surface_free(_s);
            return false;
        }
        if (array_length(live) < 12) return false;
        if (!live_burst)
        {
            live_burst = true;
            var _ok = true, _order = true, _names = 0;
            for (var _i = 0; _i < 12; _i++)
            {
                var _info = live[_i];
                if (!_info.success || _info.item_count != 1 || _info.task != _t) _ok = false;
                if (_info.timestamp != 1000 + _i * 33) _order = false;
            }
            mp_check("12 live results with a hand", _ok);
            mp_check("live timestamps in order", _order);
            mp_check_eq("live gesture", mediapipe_result_get_category(live[11].result, MediaPipeCategoryKind.Gesture, 0, 0).category_name, "Thumb_Up");
            mp_log("info live average " + string(mediapipe_task_get_stats(_t).average_ms) + " ms");
            // 6 frames at once, with a clock that goes back: the newest one always arrives
            var _b = buffer_create(64 * 64 * 4, buffer_fixed, 1);
            buffer_fill(_b, 0, buffer_u8, 90, 64 * 64 * 4);
            for (var _k = 0; _k < 6; _k++) mediapipe_submit_buffer(_t, _b, 0, 64, 64, 0, MediaPipeFormat.Rgba8, 0, _k);
            buffer_delete(_b);
            return false;
        }
        if (live[array_length(live) - 1].timestamp != 5) return false;
        var _st = mediapipe_task_get_stats(_t);
        mp_check_eq("every live frame is accounted for", _st.processed + _st.dropped + _st.failed, 18);
        mp_check("older waiting frames are dropped", _st.dropped >= 1, json_stringify(_st));
        mp_check("a clock that goes back is accepted", _st.failed == 0, json_stringify(_st));
        mp_check_eq("clear_listener", mediapipe_task_clear_listener(_t), MediaPipeStatus.Ok);
        mp_check_eq("destroy a live task", mediapipe_task_destroy(_t), MediaPipeStatus.Ok);
        mp_check_eq("its results are gone", mediapipe_result_is_valid(live[array_length(live) - 1].result), false);
        return true;
    }

    static start_bad_models = function()
    {
        var _fn = function(_i)
        {
            calls++;
            status = _i.status;
            text = _i.error_message;
        };
        var _c = bad_context(MediaPipeStatus.ModelNotFound);
        load_bad("missing model", mediapipe_task_create(MediaPipeTask.HandLandmarker, MP_MODELS + "nothing.task", undefined, method(_c, _fn)), _c);
        _c = bad_context(MediaPipeStatus.ModelInvalid);
        load_bad("model of another task", mediapipe_task_create(MediaPipeTask.HandLandmarker, MP_MODELS + "blaze_face_short_range.tflite", undefined, method(_c, _fn)), _c);
        var _b = buffer_create(4096, buffer_fixed, 1);
        buffer_fill(_b, 0, buffer_u8, 77, 4096);
        _c = bad_context(MediaPipeStatus.ModelInvalid);
        load_bad("damaged model", mediapipe_task_create_from_buffer(MediaPipeTask.ObjectDetector, _b, 0, 4096, undefined, method(_c, _fn)), _c);
        mp_check_eq("model outside the buffer", mediapipe_task_create_from_buffer(MediaPipeTask.ObjectDetector, _b, 10, 4096, undefined, _fn), MediaPipeStatus.BufferTooSmall);
        buffer_delete(_b);
        _c = bad_context(MediaPipeStatus.Cancelled);
        var _t = mediapipe_task_create(MediaPipeTask.GestureRecognizer, MP_MODELS + "gesture_recognizer.task", undefined, method(_c, _fn));
        load_bad("destroyed while loading", _t, _c);
        mediapipe_task_destroy(_t);
        // a good one from memory (HTML5 can't read an included file at once: its demo downloads models by path)
        if (!web)
        {
            var _m = buffer_load(MP_MODELS + "blaze_face_short_range.tflite");
            _c = bad_context(MediaPipeStatus.Ok);
            load_bad("model from a buffer", mediapipe_task_create_from_buffer(MediaPipeTask.FaceDetector, _m, 0, buffer_get_size(_m), undefined, method(_c, _fn)), _c);
            buffer_delete(_m);
        }
        // GameMaker ships included files in lower case on Linux: a name with capitals must still be found
        if (os_type == os_linux && !web)
        {
            _c = bad_context(MediaPipeStatus.Ok);
            load_bad("capitals in the name", mediapipe_task_create(MediaPipeTask.FaceDetector, MP_MODELS + "Blaze_Face_Short_Range.tflite", undefined, method(_c, _fn)), _c);
            _c = bad_context(MediaPipeStatus.Ok);
            load_bad("capitals in a full path", mediapipe_task_create(MediaPipeTask.FaceDetector, working_directory + "MediaPipe/Blaze_Face_Short_Range.tflite", undefined, method(_c, _fn)), _c);
        }
    }

    static update_bad_models = function()
    {
        for (var _i = 0; _i < array_length(bad_callbacks); _i++) if (bad_callbacks[_i].calls == 0) return false;
        if (frames < 30) return false;  // a second callback would come by now
        for (var _k = 0; _k < array_length(bad_callbacks); _k++)
        {
            var _c = bad_callbacks[_k];
            mp_check_eq(_c.name + ": status", _c.status, _c.want);
            mp_check_eq(_c.name + ": called once", _c.calls, 1);
            if (_c.want != MediaPipeStatus.Ok) mp_check(_c.name + ": has a message", _c.text != "");
            mp_log("info " + _c.name + ": " + string_replace_all(string_copy(_c.text, 1, 160), "\n", " "));
        }
        return true;
    }

    static check_destroy = function()
    {
        var _t = tasks.hand;
        var _r = mediapipe_detect_sprite(_t, spr_mp_thumb, 0, 200);
        mp_check_eq("destroy", mediapipe_task_destroy(_t), MediaPipeStatus.Ok);
        mp_check_eq("result of a destroyed task", mediapipe_result_is_valid(_r), false);
        mp_check_eq("detect on a destroyed task", mediapipe_detect_sprite(_t, spr_mp_thumb), MediaPipeStatus.InvalidHandle);
        mp_check_eq("destroy_all", mediapipe_destroy_all(), MediaPipeStatus.Ok);
        mp_check_eq("nothing is left", mediapipe_task_is_valid(tasks.face), false);
        mediapipe_tools_free();

        // the steady pointer
        var _s = new MediaPipeSmoother();
        _s.add(0.5, 0.5, 0);
        mp_check("smoother starts at the first point", _s.x == 0.5 && _s.y == 0.5);
        for (var _i = 1; _i < 120; _i++) _s.add(0.5 + (_i mod 2 == 0 ? 0.005 : -0.005), 0.5, _i * 33);
        mp_check_near("smoother calms shaking", _s.x, 0.5, 0.002);
        for (var _j = 120; _j < 135; _j++) _s.add(0.9, 0.5, _j * 33);
        mp_check_near("smoother follows a move", _s.x, 0.9, 0.03);
    }

    /// The demo's camera button, with GMCamera's made-up front and back cameras
    static check_camera_switch = function()
    {
        device_camera_set_test_devices(2);
        var _feed = new MpFeed(spr_mp_thumb), _list = _feed.camera_list(), _before = global.mp_camera_index;
        if (array_length(_list) < 2 || string_pos("test", _list[0].cam_id) == 0 || string_pos("test", _list[1].cam_id) == 0)
        {
            mp_log("SKIP camera switch: this machine has cameras of its own");
            return;
        }
        mp_check("the front camera comes first", _list[0].label == "Front camera" && _list[1].label == "Back camera", json_stringify(_list));
        global.mp_camera_index = 0;
        _feed.camera_start();
        mp_check("front camera open, mirrored", _feed.camera > 0 && device_camera_is_mirrored(_feed.camera), string(_feed.camera));
        _feed.camera_next();
        mp_check("back camera open, not mirrored", _feed.camera > 0 && global.mp_camera_index == 1 && !device_camera_is_mirrored(_feed.camera), string(_feed.camera));
        _feed.camera_next();
        mp_check("and the front one again", _feed.camera > 0 && global.mp_camera_index == 0 && device_camera_is_mirrored(_feed.camera), string(_feed.camera));
        _feed.free();
        mp_check_eq("the feed lets go of its camera", _feed.camera, 0);
        global.mp_camera_index = _before;
    }

    /// With GMCamera in the project: its test camera feeds a task natively
    static update_camera = function()
    {
        if (frames == 1)
        {
            camera = 0;
            camera_closed = false;
            if (asset_get_index("device_camera_open") == -1)
            {
                mp_log("SKIP native camera hand-off: GMCamera is not in this project");
                return true;
            }
            device_camera_set_test_devices(1);
            var _devices = device_camera_get_devices(), _found = "";
            for (var _i = 0; _i < array_length(_devices); _i++)
            {
                mp_log("info camera " + _devices[_i].id + " " + _devices[_i].name);
                if (string_pos("test", string_lower(_devices[_i].id)) > 0 && _found == "") _found = _devices[_i].id;
            }
            camera = device_camera_open(_found, undefined, function(_e) { mp_log("info camera event " + string(_e.type) + " " + _e.message); });
            mp_check("test camera opens", camera > 0 && _found != "", string(camera) + " " + _found);
            var _o = new MediaPipeOptions();
            _o.mode = MediaPipeMode.Live;
            load("camera", MediaPipeTask.FaceDetector, "blaze_face_short_range.tflite", _o);
            return camera <= 0;
        }
        if (waiting > 0) return false;
        if (mediapipe_task_get_camera(tasks.camera) == 0 && array_length(camera_results) == 0)
        {
            mediapipe_task_set_listener(tasks.camera, method(self, function(_i) { array_push(camera_results, _i); }));
            mp_check_eq("set_camera", mediapipe_task_set_camera(tasks.camera, camera), MediaPipeStatus.Ok);
            mp_check_eq("get_camera", mediapipe_task_get_camera(tasks.camera), camera);
        }
        if (array_length(camera_results) < 10) return false;
        var _last = camera_results[array_length(camera_results) - 1];
        if (!camera_closed)
        {
            mp_check("camera frames are analysed", _last.success && _last.image_width > 0 && camera_results[9].timestamp > camera_results[0].timestamp, json_stringify(_last));
            mp_log("info camera frame " + json_stringify(_last));
            camera_closed = true;
            device_camera_close(camera);
            return false;
        }
        if (_last.success) return false;
        mp_check_eq("closing the camera tells the listener", _last.status, MediaPipeStatus.CameraNotFound);
        mp_check_eq("the task lets go of the camera", mediapipe_task_get_camera(tasks.camera), 0);
        check_camera_switch();
        mediapipe_destroy_all();
        return true;
    }
}
