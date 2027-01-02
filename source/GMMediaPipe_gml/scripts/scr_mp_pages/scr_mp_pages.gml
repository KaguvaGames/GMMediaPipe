// GMMediaPipe demo: the pages. Each one is a Live task fed by an MpFeed, and what it draws with the results.

function mp_pages_init()
{
    global.mp_pages = [
        { title: "Magic hands", key: "fire", info: "Fire on one hand, lightning on the other, a ball between them (gesture_recognizer.task)", make: function() { return new MpPageFire(); } },
        { title: "Fruit cutter", key: "fruit", info: "The tips of your index fingers are blades (hand_landmarker.task)", make: function() { return new MpPageFruit(); } },
        { title: "Giant robot", key: "robot", info: "A robot as high as a house does what your body does (pose_landmarker_lite.task)", make: function() { return new MpPageRobot(); } },
        { title: "Another world", key: "reef", info: "The room falls away from around you, behind it is a reef (selfie_segmenter.tflite)", make: function() { return new MpPageReef(); } },
        { title: "Living things", key: "things", info: "What is found on the table gets eyes and arms, and dances (efficientdet_lite2_int8.tflite)", make: function() { return new MpPageThings(); } },
        { title: "Be the dragon", key: "dragon", info: "A dragon copies your face. Without a camera an actor plays for you (face_landmarker.task)", make: function() { return new MpPageDragon(); } },
        { title: "Hand cursor", info: "Point with your index finger, pinch to grab (gesture_recognizer.task, 8.4 MB)", make: function() { return new MpPageHand(); } },
        { title: "Pose skeleton", info: "33 landmarks of the body (pose_landmarker_lite.task, 5.8 MB)", make: function() { return new MpPagePose(); } },
        { title: "Face mask", info: "478 landmarks and 52 blendshapes (face_landmarker.task, 3.8 MB)", make: function() { return new MpPageFace(); } },
        { title: "Background removal", info: "A person / background mask (selfie_segmenter.tflite, 0.25 MB)", make: function() { return new MpPageBackground(); } },
        { title: "Objects", info: "Boxes and names of 80 everyday things (efficientdet_lite2_int8.tflite, 7.5 MB)", make: function() { return new MpPageObjects(); } },
        { title: "Game: copy the face", info: "Smile, blink, raise your eyebrows, nod... as buttons (MediaPipeFaceActions)", make: function() { return new MpPageFaceGame(); } },
        { title: "Game: look and pop", info: "Where on the screen you look, with a calibration. Coarse: big targets (MediaPipeGaze)", make: function() { return new MpPageGazeGame(); } },
        { title: "Game: forest walk", info: "March on the spot, jump, duck (MediaPipeWalker)", make: function() { return new MpPageWalkGame(); } },
    ];
}

/// (GameMaker's compiler takes no "new" among the arguments for a parent constructor)
function __mp_default_options()
{
    return new MediaPipeOptions();
}

/// What every page does: loads the task, feeds it, keeps the newest result's info
function MpPage(_type, _model, _options, _sprite) constructor
{
    feed = new MpFeed(_sprite);
    status_text = "Loading the model...";
    info = undefined;
    results = 0;
    fullscreen = false;     // the page draws its own buttons and status
    view_x = 40;
    view_y = 70;
    view_w = 800;
    view_h = 600;

    _options.mode = MediaPipeMode.Live;
    task = mediapipe_task_create(_type, MP_MODELS + _model, _options, method(self, function(_t)
    {
        status_text = _t.success ? "" : "The model did not load: " + _t.error_message;
        if (_t.success) mediapipe_task_set_listener(_t.task, method(self, __on_result));
    }));
    if (task < 0) status_text = mediapipe_last_error();

    static __on_result = function(_info)
    {
        if (!_info.success)
        {
            status_text = _info.error_message;
            return;
        }
        // a result that was on its way when the page closed, or older than the 8 newest: nothing to read any more
        if (!mediapipe_result_is_valid(_info.result)) return;
        status_text = "";
        info = _info;
        results++;
        on_result(_info);
    }

    /// Landmarks of an item, turned the way the picture is shown
    static points_of = function(_info, _item)
    {
        return mediapipe_orient(mediapipe_result_array(_info.result, MediaPipeData.Landmarks, _item), _info.rotation, _info.mirrored);
    }

    static update = function()
    {
        feed.update();
        on_update();
        if (task <= 0) return;
        if (feed.camera > 0)
        {
            // straight from the camera, on the task's own thread
            if (mediapipe_task_is_ready(task) && mediapipe_task_get_camera(task) != feed.camera) mediapipe_task_set_camera(task, feed.camera);
        }
        else if (surface_exists(feed.surface)) mediapipe_submit_surface(task, feed.surface);
    }

    static toggle_camera = function()
    {
        if (feed.camera > 0)
        {
            mediapipe_task_set_camera(task, 0);
            feed.camera_stop();
        }
        else feed.camera_start();
    }

    static next_camera = function()
    {
        mediapipe_task_set_camera(task, 0);
        feed.camera_next();
        // the games calibrate again when the camera comes on: another camera sees another picture
        if (variable_struct_exists(self, "with_camera")) with_camera = false;
    }

    static draw_picture = function()
    {
        // the biggest 800 x 600 view that keeps the picture's shape
        var _s = min(800 / feed.width, 600 / feed.height);
        view_w = feed.width * _s;
        view_h = feed.height * _s;
        view_x = 40 + (800 - view_w) / 2;
        view_y = 70 + (600 - view_h) / 2;
        if (surface_exists(feed.surface)) draw_surface_stretched(feed.surface, view_x, view_y, view_w, view_h);
    }

    static draw_status = function(_x, _y)
    {
        if (status_text != "") mp_text(view_x + 16, view_y + 16, status_text, c_yellow);
        if (feed.camera_error != "") mp_text(view_x + 16, view_y + 40, "Camera: " + feed.camera_error, c_yellow);
        if (task <= 0) return;
        var _s = mediapipe_task_get_stats(task);
        mp_text(_x, _y, "Analysis: " + string_format(_s.last_ms, 1, 1) + " ms (average " + string_format(_s.average_ms, 1, 1) + ")", c_ltgray);
        mp_text(_x, _y + 20, string(_s.processed) + " frames analysed, " + string(_s.dropped) + " dropped", c_ltgray);
    }

    static free = function()
    {
        if (task > 0) mediapipe_task_destroy(task);
        feed.free();
        on_free();
    }

    static on_result = function(_info) {}
    static on_free = function() {}
    static on_update = function() {}
    static autotest_ready = function() { return true; }
    static draw = function() { draw_picture(); }
}

// ---------------------------------------------------------------------------------------------------------------------
// Hand cursor: the index finger moves a pointer over the whole window, pinching grabs a ball
// ---------------------------------------------------------------------------------------------------------------------
function __mp_hand_options()
{
    var _o = new MediaPipeOptions();
    _o.max_results = 2;
    return _o;
}

function MpPageHand() : MpPage(MediaPipeTask.GestureRecognizer, "gesture_recognizer.task", __mp_hand_options(), spr_mp_thumb) constructor
{
    hands = [];
    smoother = new MediaPipeSmoother();
    seen = false;
    pinch = false;
    grabbed = -1;
    balls = [];
    for (var _i = 0; _i < 5; _i++) array_push(balls, { bx: 920 + 70 * (_i mod 2), by: 180 + 90 * _i, colour: make_colour_hsv(_i * 50, 200, 255) });

    static on_result = function(_info)
    {
        hands = [];
        for (var _i = 0; _i < _info.item_count; _i++)
        {
            var _g = mediapipe_result_get_category(_info.result, MediaPipeCategoryKind.Gesture, _i, 0);
            var _side = mediapipe_result_get_category(_info.result, MediaPipeCategoryKind.Handedness, _i, 0);
            array_push(hands, { points: points_of(_info, _i), gesture: _g.category_name, side: _side.category_name });
        }
        seen = _info.item_count > 0;
        if (!seen)
        {
            smoother.reset();
            pinch = false;
            return;
        }
        var _p = hands[0].points, _n = MEDIAPIPE_LANDMARK_SIZE;
        var _tip = MEDIAPIPE_HAND_INDEX_TIP * _n, _thumb = MEDIAPIPE_HAND_THUMB_TIP * _n;
        var _wrist = MEDIAPIPE_HAND_WRIST * _n, _middle = MEDIAPIPE_HAND_MIDDLE_KNUCKLE * _n;
        // between thumb and index finger, so pinching doesn't move the pointer
        smoother.add((_p[_tip] + _p[_thumb]) / 2, (_p[_tip + 1] + _p[_thumb + 1]) / 2, _info.timestamp);
        // a pinch, measured against the size of the hand. It opens a little later than it closes, so it doesn't flicker
        var _aspect = view_w / max(1, view_h);
        var _gap = point_distance(_p[_tip] * _aspect, _p[_tip + 1], _p[_thumb] * _aspect, _p[_thumb + 1]);
        var _hand = point_distance(_p[_wrist] * _aspect, _p[_wrist + 1], _p[_middle] * _aspect, _p[_middle + 1]);
        pinch = _gap < _hand * (pinch ? 0.45 : 0.3);
    }

    static draw = function()
    {
        draw_picture();
        for (var _i = 0; _i < array_length(hands); _i++)
        {
            var _h = hands[_i];
            mediapipe_draw_landmarks(_h.points, mediapipe_hand_lines(), view_x, view_y, view_w, view_h, _i == 0 ? c_lime : c_aqua, 4);
            mp_text(view_x + _h.points[0] * view_w - 30, view_y + _h.points[1] * view_h + 12, _h.side + " hand: " + _h.gesture, c_white);
        }
        // the middle 70% of the picture reaches the whole window
        var _cx = clamp((smoother.x - 0.15) / 0.7, 0, 1) * display_get_gui_width();
        var _cy = clamp((smoother.y - 0.15) / 0.7, 0, 1) * display_get_gui_height();
        if (!pinch) grabbed = -1;
        for (var _b = 0; _b < array_length(balls); _b++)
        {
            var _ball = balls[_b];
            if (seen && pinch && grabbed == -1 && point_distance(_cx, _cy, _ball.bx, _ball.by) < 40) grabbed = _b;
            if (grabbed == _b)
            {
                _ball.bx = _cx;
                _ball.by = _cy;
            }
            draw_set_colour(_ball.colour);
            draw_circle(_ball.bx, _ball.by, grabbed == _b ? 32 : 26, false);
        }
        if (seen)
        {
            draw_set_colour(pinch ? c_yellow : c_white);
            draw_circle(_cx, _cy, pinch ? 10 : 18, true);
            draw_circle(_cx, _cy, pinch ? 9 : 17, true);
            draw_circle(_cx, _cy, 3, false);
        }
        mp_text(880, 80, seen ? (pinch ? "Pinching" : "Pointing") : "Show a hand");
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Pose skeleton
// ---------------------------------------------------------------------------------------------------------------------
function MpPagePose() : MpPage(MediaPipeTask.PoseLandmarker, "pose_landmarker_lite.task", __mp_default_options(), spr_mp_yoga) constructor
{
    body = undefined;
    world = undefined;

    static on_result = function(_info)
    {
        body = _info.item_count > 0 ? points_of(_info, 0) : undefined;
        world = _info.item_count > 0 ? mediapipe_result_array(_info.result, MediaPipeData.WorldLandmarks, 0) : undefined;
    }

    static draw = function()
    {
        draw_picture();
        if (body == undefined)
        {
            mp_text(880, 80, "Nobody in the picture");
            return;
        }
        mediapipe_draw_landmarks(body, mediapipe_pose_lines(), view_x, view_y, view_w, view_h, c_aqua, 5);
        // the same body in metres, seen from the side: the z axis that the picture can't show
        mp_text(880, 80, "From the side (metres)");
        draw_set_colour(make_colour_rgb(30, 33, 40));
        draw_rectangle(880, 110, 1200, 470, false);
        var _side = array_create(array_length(world), 1);
        for (var _i = 0; _i < array_length(world); _i += MEDIAPIPE_LANDMARK_SIZE)
        {
            _side[_i] = 0.5 - world[_i + 2] * 0.5;
            _side[_i + 1] = 0.5 + world[_i + 1] * 0.5;
        }
        mediapipe_draw_landmarks(_side, mediapipe_pose_lines(), 860, 110, 360, 360, c_orange, 3);
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Face mask: a cat mask drawn on the landmarks; it blinks and opens its mouth with the face
// ---------------------------------------------------------------------------------------------------------------------
function __mp_face_options()
{
    var _o = new MediaPipeOptions();
    _o.blendshapes = true;
    return _o;
}

function MpPageFace() : MpPage(MediaPipeTask.FaceLandmarker, "face_landmarker.task", __mp_face_options(), spr_mp_thumb) constructor
{
    face = undefined;
    shapes = [];
    shape_names = [];
    show_mask = true;

    static on_result = function(_info)
    {
        face = _info.item_count > 0 ? points_of(_info, 0) : undefined;
        shapes = _info.item_count > 0 ? mediapipe_result_array(_info.result, MediaPipeData.Blendshapes, 0) : [];
        if (array_length(shape_names) == 0)
        {
            for (var _i = 0; _i < array_length(shapes); _i++)
                array_push(shape_names, mediapipe_result_get_category(_info.result, MediaPipeCategoryKind.Blendshape, 0, _i).category_name);
        }
    }

    // a landmark on the screen
    static px = function(_n) { return view_x + face[_n * MEDIAPIPE_LANDMARK_SIZE] * view_w; }
    static py = function(_n) { return view_y + face[_n * MEDIAPIPE_LANDMARK_SIZE + 1] * view_h; }

    static shape = function(_name)
    {
        for (var _i = 0; _i < array_length(shape_names); _i++) if (shape_names[_i] == _name) return shapes[_i];
        return 0;
    }

    static fan = function(_centre, _loop, _colour, _alpha)
    {
        draw_primitive_begin(pr_trianglefan);
        draw_vertex_colour(px(_centre), py(_centre), _colour, _alpha);
        for (var _i = 0; _i < array_length(_loop); _i++) draw_vertex_colour(px(_loop[_i]), py(_loop[_i]), _colour, _alpha);
        draw_primitive_end();
    }

    static ear = function(_a, _b, _ux, _uy, _size)
    {
        var _x1 = px(_a), _y1 = py(_a), _x2 = px(_b), _y2 = py(_b);
        var _mx = (_x1 + _x2) / 2 + _ux * _size, _my = (_y1 + _y2) / 2 + _uy * _size;
        draw_set_colour(make_colour_rgb(235, 140, 40));
        draw_triangle(_x1, _y1, _x2, _y2, _mx, _my, false);
        // the pink inside: the same triangle, smaller, around its middle
        var _cx = (_x1 + _x2 + _mx) / 3, _cy = (_y1 + _y2 + _my) / 3;
        draw_set_colour(make_colour_rgb(255, 190, 190));
        draw_triangle(lerp(_cx, _x1, 0.5), lerp(_cy, _y1, 0.5), lerp(_cx, _x2, 0.5), lerp(_cy, _y2, 0.5), lerp(_cx, _mx, 0.5), lerp(_cy, _my, 0.5), false);
    }

    static eye = function(_outer, _inner, _blink)
    {
        var _ex = (px(_outer) + px(_inner)) / 2, _ey = (py(_outer) + py(_inner)) / 2;
        var _r = point_distance(px(_outer), py(_outer), px(_inner), py(_inner)) * 0.75;
        var _open = max(0.08, 1 - clamp(_blink * 1.4, 0, 1));
        draw_set_colour(make_colour_rgb(190, 235, 80));
        draw_ellipse(_ex - _r, _ey - _r * 0.8 * _open, _ex + _r, _ey + _r * 0.8 * _open, false);
        draw_set_colour(c_black);
        draw_ellipse(_ex - _r * 0.22, _ey - _r * 0.72 * _open, _ex + _r * 0.22, _ey + _r * 0.72 * _open, false);
    }

    static draw_mask = function()
    {
        static _oval = [10, 338, 297, 332, 284, 251, 389, 356, 454, 323, 361, 288, 397, 365, 379, 378, 400, 377, 152, 148, 176, 149, 150,
                        136, 172, 58, 132, 93, 234, 127, 162, 21, 54, 103, 67, 109, 10];
        static _mouth = [61, 146, 91, 181, 84, 17, 314, 405, 321, 375, 291, 409, 270, 269, 267, 0, 37, 39, 40, 185, 61];
        // up, in the direction of the head
        var _dx = px(MEDIAPIPE_FACE_FOREHEAD) - px(MEDIAPIPE_FACE_CHIN), _dy = py(MEDIAPIPE_FACE_FOREHEAD) - py(MEDIAPIPE_FACE_CHIN);
        var _len = max(1, point_distance(0, 0, _dx, _dy));
        _dx /= _len;
        _dy /= _len;
        ear(21, 109, _dx - 0.35 * -_dy, _dy - 0.35 * _dx, _len * 0.42);
        ear(338, 251, _dx + 0.35 * -_dy, _dy + 0.35 * _dx, _len * 0.42);
        fan(1, _oval, make_colour_rgb(245, 155, 50), 0.88);
        eye(33, 133, shape("eyeBlinkRight"));
        eye(263, 362, shape("eyeBlinkLeft"));
        fan(13, _mouth, make_colour_rgb(120, 40, 40), 1);
        if (shape("jawOpen") > 0.15)
        {
            draw_set_colour(make_colour_rgb(255, 110, 130));
            draw_circle(px(17), py(17), _len * 0.07, false);
        }
        // nose and whiskers
        draw_set_colour(make_colour_rgb(90, 40, 40));
        draw_triangle(px(48), py(48), px(278), py(278), px(2), py(2), false);
        for (var _i = -1; _i <= 1; _i++)
        {
            draw_line_width(px(205), py(205) + _i * _len * 0.04, px(234) + (px(234) - px(1)) * 0.35, py(234) + (0.2 + _i * 0.12) * _len, 2);
            draw_line_width(px(425), py(425) + _i * _len * 0.04, px(454) + (px(454) - px(1)) * 0.35, py(454) + (0.2 + _i * 0.12) * _len, 2);
        }
    }

    static draw = function()
    {
        draw_picture();
        if (mp_button(880, 80, 150, 34, show_mask ? "Mask" : "Landmarks")) show_mask = !show_mask;
        if (face == undefined)
        {
            mp_text(880, 130, "No face in the picture");
            return;
        }
        if (show_mask) draw_mask();
        else mediapipe_draw_landmarks(face, mediapipe_face_lines(), view_x, view_y, view_w, view_h, c_aqua, 0);
        // the strongest blendshapes
        var _y = 130;
        for (var _i = 1; _i < array_length(shapes) && _y < 560; _i++)
        {
            if (shapes[_i] < 0.08) continue;
            draw_set_colour(make_colour_rgb(60, 120, 200));
            draw_rectangle(880, _y, 880 + 300 * shapes[_i], _y + 16, false);
            mp_text(886, _y, shape_names[_i], c_white);
            _y += 22;
        }
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Background removal
// ---------------------------------------------------------------------------------------------------------------------
function MpPageBackground() : MpPage(MediaPipeTask.ImageSegmenter, "selfie_segmenter.tflite", __mp_default_options(), spr_mp_thumb) constructor
{
    mask = -1;
    cut = -1;
    mode = 0;

    static on_result = function(_info)
    {
        // this model has one mask: how much each pixel is a person
        mask = mediapipe_result_mask_surface(_info.result, _info.mask_count - 1, mask);
    }

    static on_free = function()
    {
        if (surface_exists(mask)) surface_free(mask);
        if (surface_exists(cut)) surface_free(cut);
    }

    static draw_scene = function()
    {
        // an evening sky with hills
        draw_rectangle_colour(view_x, view_y, view_x + view_w, view_y + view_h, make_colour_rgb(40, 30, 90), make_colour_rgb(40, 30, 90), make_colour_rgb(250, 140, 90), make_colour_rgb(250, 140, 90), false);
        draw_set_colour(make_colour_rgb(255, 225, 150));
        draw_circle(view_x + view_w * 0.8, view_y + view_h * 0.45, 46, false);
        for (var _l = 0; _l < 3; _l++)
        {
            draw_primitive_begin(pr_trianglestrip);
            var _c = merge_colour(make_colour_rgb(110, 60, 110), make_colour_rgb(25, 20, 45), _l / 2);
            for (var _i = 0; _i <= 40; _i++)
            {
                var _hx = view_x + view_w * _i / 40;
                var _hy = view_y + view_h * (0.62 + _l * 0.11 + 0.05 * sin(_i * (0.35 + _l * 0.13) + _l * 2));
                draw_vertex_colour(_hx, _hy, _c, 1);
                draw_vertex_colour(_hx, view_y + view_h, _c, 1);
            }
            draw_primitive_end();
        }
        draw_set_colour(c_white);
    }

    static draw = function()
    {
        draw_picture();
        static _modes = ["New background", "Cut out", "Mask"];
        for (var _m = 0; _m < 3; _m++) if (mp_button(880, 80 + _m * 44, 190, 36, _modes[_m], mode == _m)) mode = _m;
        if (!surface_exists(mask) || !surface_exists(feed.surface)) return;

        // cut = the picture with the mask as its alpha (premultiplied)
        if (surface_exists(cut) && (surface_get_width(cut) != feed.width || surface_get_height(cut) != feed.height)) surface_free(cut);
        if (!surface_exists(cut)) cut = surface_create(feed.width, feed.height);
        surface_set_target(cut);
        gpu_push_state();
        gpu_set_blendenable(false);
        draw_surface(feed.surface, 0, 0);
        gpu_set_blendenable(true);
        gpu_set_blendmode_ext(bm_zero, bm_src_alpha);
        gpu_set_tex_filter(true);
        draw_surface_stretched(mask, 0, 0, feed.width, feed.height);
        gpu_pop_state();
        surface_reset_target();

        if (mode == 0) draw_scene();
        else
        {
            for (var _y = 0; _y < view_h; _y += 20)
                for (var _x = 0; _x < view_w; _x += 20)
                {
                    draw_set_colour(((_x + _y) div 20) mod 2 == 0 ? c_dkgray : c_gray);
                    draw_rectangle(view_x + _x, view_y + _y, min(view_x + _x + 19, view_x + view_w), min(view_y + _y + 19, view_y + view_h), false);
                }
            draw_set_colour(c_white);
        }
        if (mode == 2)
        {
            draw_surface_stretched(mask, view_x, view_y, view_w, view_h);
            return;
        }
        gpu_set_blendmode_ext(bm_one, bm_inv_src_alpha);
        draw_surface_stretched(cut, view_x, view_y, view_w, view_h);
        gpu_set_blendmode(bm_normal);
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Objects
// ---------------------------------------------------------------------------------------------------------------------
function __mp_object_options()
{
    var _o = new MediaPipeOptions();
    _o.max_results = 8;
    _o.min_detection_confidence = 0.4;
    return _o;
}

function MpPageObjects() : MpPage(MediaPipeTask.ObjectDetector, "efficientdet_lite2_int8.tflite", __mp_object_options(), spr_mp_dogs) constructor
{
    boxes = [];

    static on_result = function(_info)
    {
        boxes = [];
        for (var _i = 0; _i < _info.item_count; _i++)
        {
            var _b = mediapipe_result_array(_info.result, MediaPipeData.Box, _i);
            var _c = mediapipe_result_get_category(_info.result, MediaPipeCategoryKind.Object, _i, 0);
            // two corners, turned like the picture
            var _p = mediapipe_orient([_b[0], _b[1], _b[0] + _b[2], _b[1] + _b[3]], _info.rotation, _info.mirrored, 2);
            array_push(boxes, { x1: min(_p[0], _p[2]), y1: min(_p[1], _p[3]), x2: max(_p[0], _p[2]), y2: max(_p[1], _p[3]), label: _c.category_name, score: _b[4] });
        }
    }

    static draw = function()
    {
        draw_picture();
        for (var _i = 0; _i < array_length(boxes); _i++)
        {
            var _b = boxes[_i];
            draw_set_colour(make_colour_hsv((_i * 47) mod 255, 220, 255));
            for (var _k = 0; _k < 3; _k++) draw_rectangle(view_x + _b.x1 * view_w + _k, view_y + _b.y1 * view_h + _k, view_x + _b.x2 * view_w - _k, view_y + _b.y2 * view_h - _k, true);
            mp_text(view_x + _b.x1 * view_w + 8, view_y + _b.y1 * view_h + 8, _b.label + " " + string(round(_b.score * 100)) + "%");
            mp_text(880, 80 + _i * 22, _b.label + " " + string(round(_b.score * 100)) + "%");
        }
    }
}
