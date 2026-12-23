// GMMediaPipe demo: the last part of the self-test on a phone with GMCamera in the project. A person in front of the
// real front camera: one hand, then head and shoulders, then the face. Only counts, scores and times are logged: no
// picture of the camera is kept, saved or sent anywhere. 3 = DeviceCameraPermission.Granted. Without a camera permission the checks fail, nothing crashes.

#macro MP_LIVE_SECONDS 25          // per part
#macro MP_LIVE_PERMISSION_WAIT 180 // seconds for the person to answer the permission question

function MpLiveCamera() constructor
{
    prompt = "";            // what the person should do, drawn big by obj_mp_tests
    __state = 0;
    __from = 0;
    __answer = undefined;
    __camera = 0;
    __part = -1;
    __tasks = [];
    __loaded = 0;
    __count = undefined;
    __face = undefined;
    __copy = -1;
    __light = [];
    static __parts = [
        { name: "hand", say: "Show one hand to the front camera, fingers spread" },
        { name: "pose", say: "Hold the phone at arm's length: head and shoulders in the picture" },
        { name: "face", say: "Look at the front camera. Smile, open your mouth, raise your eyebrows" },
        // the same, through a copy of the camera's picture in GML instead of the native hand-off: tells a missing person from a hand-off fault
        { name: "face, copied picture", say: "Keep looking at the front camera" },
    ];

    static wanted = function()
    {
        return (os_type == os_android || os_type == os_ios) && os_browser == browser_not_a_browser && asset_get_index("device_camera_open") != -1;
    }

    /// Called every step; true when finished
    static update = function()
    {
        switch (__state)
        {
            case 0:
                if (!wanted())
                {
                    mp_log("SKIP live camera: only on a phone with GMCamera in the project");
                    return true;
                }
                device_camera_set_test_devices(0);
                prompt = "Camera test: please tap Allow";
                mp_log("info live camera: asking for the camera permission");
                __from = current_time;
                device_camera_request_permission(method(self, function(_r) { __answer = _r; }));
                __state = 1;
                return false;
            case 1:
                if (__answer == undefined)
                {
                    if (current_time - __from < MP_LIVE_PERMISSION_WAIT * 1000) return false;
                    mp_check("live camera: permission answered", false, "no answer in " + string(MP_LIVE_PERMISSION_WAIT) + " s");
                    return __finish();
                }
                mp_log("info live camera: permission answer after " + string(round((current_time - __from) / 1000)) + " s: " + string(__answer.permission));
                if (!mp_check("live camera: permission granted", __answer.permission == 3, "answer " + string(__answer.permission) + " " + string(__answer.message)))
                    return __finish();
                __open();
                __state = __camera > 0 ? 2 : 9;
                if (__camera <= 0) return __finish();
                return false;
            case 2:
                if (__loaded < 3 && current_time - __from < 30000) return false;
                mp_check("live camera: three tasks loaded", __loaded == 3, string(__loaded));
                __state = 3;
                __next_part();
                return false;
            case 3:
                var _t = (current_time - __from) / 1000;
                prompt = __parts[__part].say + "  (" + string(max(0, ceil(MP_LIVE_SECONDS + 3 - _t))) + ")";
                if (__part == 3) __submit_copy();
                if (_t < MP_LIVE_SECONDS + 3) return false;
                __report();
                if (__part < 3)
                {
                    __next_part();
                    return false;
                }
                return __finish();
        }
        return true;
    }

    static __open = function()
    {
        var _devices = device_camera_get_devices(), _front = "";
        for (var _i = 0; _i < array_length(_devices); _i++)
            if (_devices[_i].facing == 1 && _front == "") _front = _devices[_i].id;
        mp_log("info live camera: " + string(array_length(_devices)) + " cameras, front one " + (_front != "" ? "found" : "missing"));
        // GMCamera's names are not known when it is not in the project: 1 = DeviceCameraFacing.Front
        var _make_options = asset_get_index("DeviceCameraOptions");
        var _o = new _make_options();
        _o.facing = 1;
        _o.width = 640;
        _o.height = 480;
        __camera = device_camera_open(_front, _o, function(_e) { if (_e.type != 0) mp_log("info live camera event " + string(_e.type) + " " + string(_e.message)); });
        mp_check("live camera: front camera opens", __camera > 0, string(__camera));
        if (__camera <= 0) return;
        static _make = [
            [MediaPipeTask.HandLandmarker, "hand_landmarker.task"],
            [MediaPipeTask.PoseLandmarker, "pose_landmarker_lite.task"],
            [MediaPipeTask.FaceLandmarker, "face_landmarker.task"],
        ];
        for (var _i = 0; _i < 3; _i++)
        {
            var _opt = new MediaPipeOptions();
            _opt.mode = MediaPipeMode.Live;
            if (_i == 2) _opt.blendshapes = true;
            array_push(__tasks, mediapipe_task_create(_make[_i][0], MP_MODELS + _make[_i][1], _opt, method(self, function(_r) { if (_r.success) __loaded++; else mp_log("info live load failed: " + _r.error_message); })));
        }
        __from = current_time;
    }

    static __next_part = function()
    {
        if (__part >= 0) mediapipe_task_set_camera(__tasks[min(__part, 2)], 0);
        __part++;
        __count = { results: 0, seen: 0, score: 0, ms: 0, first_seen_ms: -1, size: "" };
        __light = [];
        __face = __part == 2 ? new MediaPipeFaceActions() : undefined;
        if (__face != undefined) __face.calibrate(800);
        mediapipe_task_set_listener(__tasks[min(__part, 2)], method(self, __on_result));
        if (__part < 3) mediapipe_task_set_camera(__tasks[__part], __camera);
        __from = current_time;
        mp_log("info live " + __parts[__part].name + ": the person is asked: " + __parts[__part].say);
    }

    static __on_result = function(_info)
    {
        if (!_info.success || __count == undefined) return;
        __count.results++;
        __count.ms += _info.inference_ms;
        __count.size = string(_info.image_width) + "x" + string(_info.image_height) + " turned " + string(_info.rotation) + (_info.mirrored ? " mirrored" : "");
        if (_info.item_count < 1) return;
        __count.seen++;
        if (__count.first_seen_ms < 0) __count.first_seen_ms = current_time - __from;
        switch (__part)
        {
            case 0: __count.score += mediapipe_result_get_category(_info.result, MediaPipeCategoryKind.Handedness, 0, 0).score; break;
            case 1:
                // how sure the model is that nose and shoulders are in the picture
                var _p = mediapipe_result_array(_info.result, MediaPipeData.Landmarks, 0);
                __count.score += (_p[3] + _p[11 * 5 + 3] + _p[12 * 5 + 3]) / 3;
                break;
            case 3: __count.score += 1; break;
            case 2:
                __count.score += 1;
                __face.update(_info);
                __face.step();
                break;
        }
    }

    static __report = function()
    {
        var _c = __count, _name = __parts[__part].name;
        var _line = "info live " + _name + ": " + string(_c.results) + " results in " + string(MP_LIVE_SECONDS + 3) + " s, " + string(_c.seen) + " with a " + _name
                    + ", mean score " + string_format(_c.seen > 0 ? _c.score / _c.seen : 0, 1, 2) + ", mean " + string_format(_c.results > 0 ? _c.ms / _c.results : 0, 1, 1)
                    + " ms per picture, first seen after " + string(round(_c.first_seen_ms)) + " ms, picture " + _c.size
                    + (array_length(__light) > 0 ? ", mean brightness of the copied picture " + string_format(__mediapipe_median(__light), 1, 0) + " of 255" : "");
        if (__face != undefined)
        {
            var _names = ["smile", "mouth", "blinkL", "blinkR", "eyes", "brows", "kiss", "tiltL", "tiltR", "nod", "shake"], _s = "";
            for (var _i = 0; _i < MediaPipeFaceAction.Count; _i++) _s += " " + _names[_i] + "=" + string_format(__face.amount(_i), 1, 2);
            _line += ", calibrated " + string(__face.calibrated) + ", last amounts" + _s;
        }
        mp_log(_line);
        mp_check("live " + _name + ": camera pictures analysed", _c.results >= 10, string(_c.results));
        mp_check("live " + _name + ": seen in the camera", _c.seen >= 5, string(_c.seen));
    }

    /// Part 3: the camera's picture copied into a GML buffer and given to the task like any picture. Only a brightness
    /// number is kept from it.
    static __submit_copy = function()
    {
        var _task = __tasks[2];
        if (mediapipe_task_get_stats(_task).working > 0) return;
        var _w = device_camera_get_width(__camera), _h = device_camera_get_height(__camera);
        if (_w <= 0 || _h <= 0) return;
        if (__copy == -1 || buffer_get_size(__copy) < _w * _h * 4)
        {
            if (__copy != -1) buffer_delete(__copy);
            __copy = buffer_create(_w * _h * 4, buffer_fixed, 1);
        }
        if (device_camera_read_rgba(__camera, __copy, 0, false) <= 0) return;
        var _sum = 0, _n = 0;
        for (var _i = 0; _i < _w * _h; _i += 997)
        {
            _sum += buffer_peek(__copy, _i * 4, buffer_u8) + buffer_peek(__copy, _i * 4 + 1, buffer_u8) + buffer_peek(__copy, _i * 4 + 2, buffer_u8);
            _n += 3;
        }
        array_push(__light, _sum / max(1, _n));
        mediapipe_submit_buffer(_task, __copy, 0, _w, _h, 0, MediaPipeFormat.Rgba8, 0, current_time);
    }

    static __finish = function()
    {
        if (__copy != -1) buffer_delete(__copy);
        __copy = -1;
        prompt = "";
        for (var _i = 0; _i < array_length(__tasks); _i++) if (__tasks[_i] > 0) mediapipe_task_destroy(__tasks[_i]);
        __tasks = [];
        if (__camera > 0) device_camera_close(__camera);
        __camera = 0;
        __count = undefined;
        return true;
    }
}
