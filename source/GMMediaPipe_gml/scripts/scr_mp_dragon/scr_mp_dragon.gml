// The page "Be the dragon": a dragon copies the face that GMMediaPipe finds. Without a camera the drawn player (scr_mp_player) plays in front of a
// pretend one, and MediaPipe really looks at that picture, it is told nothing. With a camera, it is you.

/// The widest picture that this graphics card draws in less than 24 ms
function mp_best_width(_sizes, _draw)
{
    surface_getpixel(_draw(320), 2, 2);             // the first picture also makes the shader ready
    var _t0 = get_timer(), _s = -1;
    repeat (4) _s = _draw(480);
    surface_getpixel(_s, 2, 2);
    var _ms = (get_timer() - _t0) / 4000, _best = _sizes[0];
    for (var _i = 1; _i < array_length(_sizes); _i++) if (_ms * sqr(_sizes[_i] / 480) < 24) _best = _sizes[_i];
    return _best;
}

/// The dragon on the surface that is the target now. _f: a struct with the face
function mp_dragon_draw(_w, _h, _time, _near, _aside, _f, _fire, _wings)
{
    var _set = function(_name, _a, _b, _c, _d) { shader_set_uniform_f(shader_get_uniform(shd_mp_dragon, _name), _a, _b, _c, _d); };
    shader_set(shd_mp_dragon);
    _set("u_view", _w / _h, _time, _aside, _near);
    _set("u_talk", _f.open, _f.shut_right, _f.brows, _f.shut_left);
    _set("u_more", _f.smile, _f.kiss, _fire, _wings);
    _set("u_head", degtorad(_f.yaw), degtorad(_f.pitch), degtorad(_f.roll), 0);
    gpu_set_blendenable(false);
    mp_cover(_w, _h, -1, _w > 1000 ? 12 : 1);
    gpu_set_blendenable(true);
    shader_reset();
}

/// A face: 0..1 for what it does (left and right as in the picture), degrees for the head
function MpDragonFace() constructor
{
    open = 0;
    smile = 0;
    kiss = 0;
    brows = 0;
    shut_left = 0;
    shut_right = 0;
    yaw = 0;
    pitch = 0;
    roll = 0;
}

/// What the drawn player's face does (12 seconds)
function mp_act_dragon(_p, _t)
{
    var _on = function(_t, _a, _b, _in = 0.22) { return mp_ramp(_t, _a, _a + _in) * (1 - mp_ramp(_t, _b - _in, _b)); };
    var _roar = _on(_t, 1.5, 4.0, 0.3), _roar2 = _on(_t, 9.3, 11.4, 0.3), _wow = _on(_t, 7.2, 8.9), _blink = max(_on(_t, 0.95, 1.20, 0.08), _on(_t, 8.95, 9.2, 0.08), _on(_t, 4.9, 5.7, 0.12), _on(_t, 6.2, 6.5, 0.1));
    _p.smile = 0.30 + 0.65 * max(_on(_t, -1, 1.4), _on(_t, 4.3, 7.1), _on(_t, 11.3, 13));
    _p.open = max(_roar, _roar2, _wow * 0.45, 0.16 * _on(_t, -1, 1.2));
    _p.brows = max(_roar * 0.6, _roar2 * 0.6, _wow, 0.35 * _on(_t, 0, 1.3));
    _p.shut_left = _blink;
    _p.shut_right = _blink;
    _p.yaw = 20 * sin(_t * 2.3) * _on(_t, -1, 1.5, 0.4) + 22 * sin((_t - 1.9) * 2.9) * _roar + 20 * sin((_t - 9.6) * 3.1) * _roar2 + 8 * sin(_t * 1.1) * _wow;
    _p.roll = -14 * _on(_t, 4.4, 6.0, 0.4) + 15 * _on(_t, 6.0, 7.2, 0.4) + 2.5 * sin(_t * 1.4);
    _p.pitch = -5 * max(_roar, _roar2) + 2 * sin(_t * 1.7);
    _p.gaze = [0, 0];
    _p.at = [0.02 * _p.yaw * 0.2, 0.03 * sin(_t * 2), 0.15 * max(_roar, _roar2)];
    for (var _i = 0; _i < 2; _i++)
    {
        var _h = _i == 0 ? _p.right : _p.left, _s = _i == 0 ? 1 : -1;
        _h.wrist = [-_s * 1.5, -5.2, 1.2];
    }
}

function MpPageDragon() : MpShowPage(MediaPipeTask.FaceLandmarker, "face_landmarker.task", __mp_face_options(), mp_act_dragon, 12) constructor
{
    var _big = film ? feed.paint_h : 480;
    feed.paint_w = round(_big * 0.72);
    feed.paint_h = _big;
    feed.view.zoom = 3.9;
    feed.view.eye = [0, -0.1, 8];
    feed.view.aim = [0, -0.32, 0];
    hint = "The dragon does what your face does: open your mouth, smile, close your eyes, lift your eyebrows, turn your head.";
    scene = -1;
    found = new MpDragonFace();     // what MediaPipe says
    face = new MpDragonFace();      // the dragon, a little behind
    seen = false;
    points = [];
    shape_names = [];
    fire = 0;

    static on_result = function(_info)
    {
        seen = _info.item_count > 0;
        if (!seen) return;
        points = points_of(_info, 0);
        if (array_length(shape_names) == 0)
        {
            var _n = array_length(mediapipe_result_array(_info.result, MediaPipeData.Blendshapes, 0));
            for (var _i = 0; _i < _n; _i++) array_push(shape_names, mediapipe_result_get_category(_info.result, MediaPipeCategoryKind.Blendshape, 0, _i).category_name);
        }
        shapes = mediapipe_result_array(_info.result, MediaPipeData.Blendshapes, 0);
        // the player's own left is on the right of a picture that is not a mirror
        var _m = _info.mirrored, _p = points, _s = MEDIAPIPE_LANDMARK_SIZE, _f = found, _aspect = feed.width / feed.height;
        var _far = function(_p, _a, _b, _aspect) { var _s = MEDIAPIPE_LANDMARK_SIZE; return point_distance(_p[_a * _s] * _aspect, _p[_a * _s + 1], _p[_b * _s] * _aspect, _p[_b * _s + 1]); };
        var _tall = max(_far(_p, 10, 152, _aspect), 0.01);
        gap = _far(_p, 13, 14, _aspect) / _tall;
        var _l = shape("eyeBlinkLeft"), _r = shape("eyeBlinkRight");
        _f.open = clamp(max(gap * 5.5 - 0.1, shape("jawOpen") * 1.5 - 0.15), 0, 1);
        // one eye alone: the model gives the other one a part of it too
        var _both = min(_l, _r), _shut = clamp((max(_l, _r) - 0.2) * 4, 0, 1) * clamp(_both * 12 - 0.8, 0, 1);      // or both of them
        _l = max(clamp((_l - _both * 0.6) * 3 - 0.15, 0, 1), _shut);
        _r = max(clamp((_r - _both * 0.6) * 3 - 0.15, 0, 1), _shut);
        _f.shut_right = _m ? _r : _l;
        _f.shut_left = _m ? _l : _r;
        _f.smile = clamp((shape("mouthSmileLeft") + shape("mouthSmileRight")) * 0.75 - 0.1, 0, 1);
        _f.kiss = shape("mouthPucker");
        _f.brows = clamp(max(shape("browInnerUp"), (shape("browOuterUpLeft") + shape("browOuterUpRight")) / 2) * 1.4 - 0.1, 0, 1);
        var _a = mediapipe_head_angles(_p, _aspect);
        _f.yaw = -_a[0];
        _f.pitch = -_a[1] * 0.5;
        _f.roll = -_a[2];
    };
    shapes = [];
    gap = 0;
    static shape = function(_name)
    {
        for (var _i = 0; _i < array_length(shape_names); _i++) if (shape_names[_i] == _name) return shapes[_i];
        return 0;
    };

    static simulate = function(_dt)
    {
        var _k = 1 - exp(-_dt * 22), _names = ["open", "smile", "kiss", "brows", "shut_left", "shut_right", "yaw", "pitch", "roll"];
        for (var _i = 0; _i < 9; _i++) face[$ _names[_i]] = lerp(face[$ _names[_i]], seen ? found[$ _names[_i]] : 0, _k);
        fire = clamp(fire + (face.open > 0.72 ? 2.6 : -3.2) * _dt, 0, 1);
    };
    static autotest_ready = function() { return seen && feed.time > feed.length * 0.72; };

    game_wide = 0;
    static paint_dragon = function(_pixels)
    {
        var _h = round(_pixels * 9 / 16);
        scene = mp_surface(scene, _pixels, _h);
        surface_set_target(scene);
        mp_dragon_draw(_pixels, _h, clock, 2.5, 0.52, face, fire, max(face.open, face.brows * 0.6));
        surface_reset_target();
        return scene;
    };
    static before = function(_w, _h)
    {
        if (game_wide == 0) game_wide = film ? round(_w * 0.9) : mp_best_width([360, 480, 640, 800, 960, 1280], method(self, function(_p) { return paint_dragon(_p); }));
        paint_dragon(game_wide);
    };
    static on_close = function() { if (surface_exists(scene)) surface_free(scene); };
    static compose = function(_w, _h)
    {
        draw_surface_stretched(scene, 0, 0, _w, _h);
        panel_draw(_w, _h);
    };
    static lights = function(_w, _h)
    {
        panel_edge(_h, make_colour_rgb(255, 190, 120));
        if (!seen) return;
        // what MediaPipe finds: 478 points and its lines for the face
        var _p = panel(_w, _h), _s = MEDIAPIPE_LANDMARK_SIZE, _n = array_length(points), _c = make_colour_rgb(50, 220, 170), _l = mediapipe_face_lines(), _r = _h * 0.0016;
        draw_set_alpha(0.55);
        for (var _i = 0; _i < _n; _i += _s) { var _x = _p[0] + points[_i] * _p[2], _y = _p[1] + points[_i + 1] * _p[3]; draw_set_colour(_c); draw_rectangle(_x - _r, _y - _r, _x + _r, _y + _r, false); }
        draw_set_colour(c_white);
        draw_set_alpha(0.75);
        for (var _i = 0; _i < array_length(_l) - 1; _i += 2)
        {
            var _a = _l[_i] * _s, _b = _l[_i + 1] * _s;
            mp_line(_p[0] + points[_a] * _p[2], _p[1] + points[_a + 1] * _p[3], _p[0] + points[_b] * _p[2], _p[1] + points[_b + 1] * _p[3], _h * 0.0042, _c);
        }
        draw_set_alpha(1);
    };
}
