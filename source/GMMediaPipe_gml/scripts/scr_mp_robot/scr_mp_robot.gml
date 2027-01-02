// The page "Giant robot": the robot takes the pose that MediaPipe finds. Rocks fall from the sky: strike them.

/// The joints of the robot from the 33 points of a body in metres (MediaPipe's world landmarks: x to the right of the picture, y down, z away
/// from the camera when it grows). Only the directions of the limbs count: the robot has its own lengths
function mp_robot_joints(_world, _stride)
{
    var _at = function(_w, _n, _stride) { var _i = _n * _stride; return [_w[_i], -_w[_i + 1], -_w[_i + 2]]; };
    var _p = [];
    for (var _i = 0; _i < 33; _i++) array_push(_p, _at(_world, _i, _stride));
    // her right is on the left of the picture: 12, 14, 16 and 24, 26, 28
    var _hip = mp3_mix(_p[23], _p[24], 0.5), _top = mp3_mix(_p[11], _p[12], 0.5);
    var _up = mp3_unit(mp3_sub(_top, _hip)), _side = mp3_unit(mp3_sub(_p[11], _p[12]));
    _up = mp3_unit(mp3_mix(_up, [0, 1, 0], 0.35));         // the depth is the least sure
    _side = mp3_unit(mp3_add(_side, _up, -mp3_dot(_side, _up)));
    var _ahead = mp3_cross(_side, _up);
    var _dir = function(_a, _b) { return mp3_unit(mp3_sub(_b, _a)); };
    var _h = [0, 0, 0], _chest = mp3_add(_h, _up, 2.55);
    var _hr = mp3_add(mp3_add(_h, _side, -0.72), [0, 1, 0], -0.35), _hl = mp3_add(mp3_add(_h, _side, 0.72), [0, 1, 0], -0.35);
    var _sr = mp3_add(mp3_add(_chest, _side, -2.25), _up, 0.75), _sl = mp3_add(mp3_add(_chest, _side, 2.25), _up, 0.75);
    var _er = mp3_add(_sr, _dir(_p[12], _p[14]), 2.05), _el = mp3_add(_sl, _dir(_p[11], _p[13]), 2.05);
    var _wr = mp3_add(_er, _dir(_p[14], _p[16]), 1.95), _wl = mp3_add(_el, _dir(_p[13], _p[15]), 1.95);
    var _flat = function(_d) { return mp3_unit([_d[0], _d[1], _d[2] * 0.6]); };
    var _kr = mp3_add(_hr, _flat(_dir(_p[24], _p[26])), 2.35), _kl = mp3_add(_hl, _flat(_dir(_p[23], _p[25])), 2.35);
    var _fr = mp3_add(_kr, _flat(_dir(_p[26], _p[28])), 2.45), _fl = mp3_add(_kl, _flat(_dir(_p[25], _p[27])), 2.45);
    var _head = mp3_add(_chest, _up, 2.45);
    // the lower foot stands on the ground
    var _rise = 0.68 - min(_fr[1], _fl[1]), _list = [_chest, _h, _head, [0, 0, 0], _sr, _er, _wr, _sl, _el, _wl, _hr, _kr, _fr, _hl, _kl, _fl], _out = [];
    for (var _i = 0; _i < 16; _i++) array_push(_out, _list[_i][0], _list[_i][1] + _rise, _list[_i][2], 0);
    return { joints: _out, ways: [_side[0], _side[1], _side[2], 0, _up[0], _up[1], _up[2], 0, _ahead[0], _ahead[1], _ahead[2], 0] };
}

/// A body that stands still, for as long as MediaPipe hasn't found one: points without a direction between them give a robot without a shape
function mp_robot_rest()
{
    static _list = [[11, 0.18, -0.50], [13, 0.30, -0.25], [15, 0.34, 0.02], [23, 0.10, 0], [25, 0.11, 0.42], [27, 0.12, 0.82]]; // her left side: number, x, y
    var _w = array_create(165, 0);
    for (var _i = 0; _i < 6; _i++)
    {
        var _l = _list[_i], _a = _l[0] * 5, _b = _a + 5;
        _w[_a] = _l[1];
        _w[_b] = -_l[1];
        _w[_a + 1] = _l[2];
        _w[_b + 1] = _l[2];
    }
    return _w;
}

/// When the rocks of the drawn player's show arrive, and where: [second, x, y, z]
function mp_robot_rocks()
{
    return [[1.25, 6.0, 11.2, 1.5], [2.45, -6.0, 11.4, 1.5], [3.95, 0.2, 14.6, 1.0], [5.45, 6.4, 8.6, 1.8], [6.65, -6.4, 8.4, 1.8], [8.05, -6.0, 11.6, 1.2], [8.20, 6.0, 11.6, 1.2]];
}
/// What the drawn player does (12 seconds)
function mp_act_robot(_p, _t)
{
    static _right = [[0, [-1.15, -2.0, 1.7]], [1.0, [-1.3, -2.2, 1.5]], [1.25, [-1.5, -2.2, 1.3]], [1.9, [-1.1, -2.1, 1.5]], [2.2, [-0.9, -2.3, 1.2]], [2.45, [-3.95, 0.5, 0.7]], [2.75, [-3.9, 0.5, 0.7]], [3.3, [-1.5, -2.0, 1.5]], [3.7, [-1.2, -1.6, 1.5]], [3.95, [-0.75, 1.75, 0.5]], [4.4, [-0.8, 1.7, 0.5]],
        [5.0, [-1.2, -2.0, 1.6]], [5.45, [-1.4, -2.1, 1.5]], [6.3, [-0.8, -2.2, 1.2]], [6.65, [-4.3, -1.5, 0.8]], [7.0, [-4.2, -1.5, 0.8]], [7.7, [-1.0, -2.2, 1.5]], [8.05, [-3.9, 0.7, 0.5]], [8.6, [-3.8, 0.7, 0.5]], [9.3, [-3.1, 0.3, 0.5]], [10.8, [-3.0, 0.45, 0.5]], [11.5, [-1.15, -2.0, 1.7]], [12, [-1.15, -2.0, 1.7]]];
    static _left = [[0, [0.9, -2.2, 1.3]], [0.95, [0.9, -2.3, 1.1]], [1.25, [3.95, 0.4, 0.7]], [1.55, [3.9, 0.4, 0.7]], [2.1, [1.3, -2.0, 1.6]], [2.45, [1.4, -2.1, 1.4]], [3.3, [1.3, -2.0, 1.5]], [3.7, [1.2, -1.6, 1.5]], [3.95, [0.75, 1.75, 0.5]], [4.4, [0.8, 1.7, 0.5]],
        [5.1, [0.8, -2.2, 1.2]], [5.45, [4.3, -1.4, 0.8]], [5.8, [4.2, -1.4, 0.8]], [6.4, [1.2, -2.0, 1.6]], [7.0, [1.3, -2.1, 1.5]], [7.8, [1.0, -2.2, 1.5]], [8.2, [3.9, 0.7, 0.5]], [8.6, [3.8, 0.7, 0.5]], [9.3, [3.1, 0.3, 0.5]], [10.8, [3.0, 0.45, 0.5]], [11.5, [1.15, -2.0, 1.7]], [12, [0.9, -2.2, 1.3]]];
    static _move = [[0, [0, -5.15]], [1.0, [-0.35, -5.2]], [1.25, [0.45, -5.1]], [1.9, [0.3, -5.25]], [2.45, [-0.45, -5.1]], [3.2, [0, -5.5]], [3.7, [0, -5.9]], [3.95, [0, -4.98]], [4.6, [0, -5.1]], [5.1, [-0.3, -5.4]], [5.45, [0.5, -5.3]], [6.2, [0.3, -5.4]], [6.65, [-0.5, -5.3]], [7.6, [0, -5.9]], [8.1, [0, -5.0]], [9.2, [0, -5.05]], [10.8, [0, -5.05]], [12, [0, -5.15]]];
    var _r = mp_keys(_right, _t), _l = mp_keys(_left, _t), _m = mp_keys(_move, _t), _s = sin(_t * 9) * 0.03;
    _p.hips = [_m[0], _m[1] + _s, -0.1];
    _p.at = [_m[0] * 1.25, _m[1] + 4.9 + _s, 0];
    _p.lean = -_m[0] * 9;
    _p.twist = (_r[2] - _l[2]) * 14;
    _p.foot_right = [-1.35, -9.9, 0.1];
    _p.foot_left = [1.35, -9.9, 0.1];
    _p.knees = 0.45;
    _p.right.wrist = [_r[0] + _m[0], _r[1] + _m[1] + 5.1, _r[2]];
    _p.left.wrist = [_l[0] + _m[0], _l[1] + _m[1] + 5.1, _l[2]];
    var _ro = clamp((abs(_r[0]) - 1.6) / 1.6, 0, 1), _lo = clamp((abs(_l[0]) - 1.6) / 1.6, 0, 1), _flex = mp_ramp(_t, 8.7, 9.3) * (1 - mp_ramp(_t, 10.9, 11.5));
    _p.right.up = mp3_mix(mp3_mix([0.15, 1, 0.25], [-1, 0.55, 0], _ro), [0.35, 1, 0], _flex);
    _p.left.up = mp3_mix(mp3_mix([-0.15, 1, 0.25], [1, 0.55, 0], _lo), [-0.35, 1, 0], _flex);
    _p.right.palm = mp3_mix([0.9, 0, -0.2], [0.1, -0.3, 1], _ro);
    _p.left.palm = mp3_mix([-0.9, 0, -0.2], [-0.1, -0.3, 1], _lo);
    _p.right.pole = mp3_mix(mp3_mix([-0.5, -1, -0.2], [-0.2, -1, 0], _ro), [-0.9, -0.5, 0], _flex);
    _p.left.pole = mp3_mix(mp3_mix([0.5, -1, -0.2], [0.2, -1, 0], _lo), [0.9, -0.5, 0], _flex);
    _p.right.shape = mp_hand_shape("fist");
    _p.left.shape = mp_hand_shape("fist");
    _p.yaw = 20 * (_lo - _ro);
    _p.pitch = -10 * mp_ramp(_t, 3.6, 3.9) * (1 - mp_ramp(_t, 4.4, 4.9)) - 3;
    _p.smile = 0.5 + 0.5 * _flex;
    _p.open = 0.45 * max(_lo, _ro) * (1 - _flex) + 0.15 * _flex;
    _p.brows = 0.3;
}

function MpPageRobot() : MpShowPage(MediaPipeTask.PoseLandmarker, "pose_landmarker_lite.task", __mp_default_options(), mp_act_robot, 12) constructor
{
    var _big = film ? feed.paint_h : 480;
    feed.paint_w = round(_big * 0.70);
    feed.paint_h = _big;
    feed.view.zoom = 2.12;
    feed.view.eye = [0.5, -2.9, 18];
    feed.view.aim = [0, -3.95, 0];
    feed.view.ground = 1;
    feed.view.bright = 1.1;
    hint = "Stand back until your whole body is in the picture: the robot does what you do. Strike the rocks.";
    world = [];
    points = [];
    seen = 0;
    eye = [0, 0, 0];
    aim = [0, 0, 0];
    zoom = 2.0;
    aside = 0.52;
    rocks = [];
    planned = 0;
    was = 0;
    boom = [0, 0, 0, 0];
    shake = 0;
    score = 0;
    scene = -1;
    robot = mp_robot_joints(mp_robot_rest(), 5);

    static on_result = function(_info)
    {
        if (_info.item_count <= 0) return;
        var _w = mediapipe_result_array(_info.result, MediaPipeData.WorldLandmarks, 0), _n = array_length(_w);
        points = points_of(_info, 0);
        if (_info.mirrored)
        {
            // like a mirror: her right arm is the robot's left one
            static _twin = [0, 4, 5, 6, 1, 2, 3, 8, 7, 10, 9, 12, 11, 14, 13, 16, 15, 18, 17, 20, 19, 22, 21, 24, 23, 26, 25, 28, 27, 30, 29, 32, 31];
            var _m = array_create(_n, 0);
            for (var _i = 0; _i < 33; _i++) for (var _k = 0; _k < 5; _k++) _m[_i * 5 + _k] = _w[_twin[_i] * 5 + _k] * (_k == 0 ? -1 : 1);
            _w = _m;
        }
        fresh = _w;
        if (array_length(world) != _n) { world = array_create(_n, 0); array_copy(world, 0, _w, 0, _n); }
        seen = 0.5;
    };
    fresh = [];

    /// Where a place of the robot's world is on the screen: [across, down] in heights of the screen
    static project = function(_p)
    {
        var _w = mp3_unit(mp3_sub(aim, eye)), _u = mp3_unit(mp3_cross(_w, [0, 1, 0])), _v = mp3_cross(_u, _w), _d = mp3_sub(_p, eye), _z = max(mp3_dot(_d, _w), 0.1);
        return [(mp3_dot(_d, _u) / _z * zoom + aside + 16 / 9) / 2, (1 - mp3_dot(_d, _v) / _z * zoom) / 2];
    };
    static blow = function(_at, _hit)
    {
        boom = [_at[0], _at[1], _at[2], _hit ? 1 : 0.35];
        shake = _hit ? 1 : 0.5;
        if (_hit) score++;
        var _s = project(_at);
        repeat (_hit ? 90 : 25)
        {
            var _a = random(360), _v = random_range(0.15, 1.5) * random(1);
            spark(_s[0], _s[1], lengthdir_x(_v, _a), lengthdir_y(_v, _a) - 0.15, random_range(0.5, 1.5), random_range(0.004, 0.012), choose(make_colour_rgb(255, 160, 50), make_colour_rgb(255, 90, 20), make_colour_rgb(255, 225, 160)), 0.55);
        }
    };
    static simulate = function(_dt)
    {
        seen -= _dt;
        var _k = 1 - exp(-_dt * 26), _n = array_length(world);
        for (var _i = 0; _i < _n; _i++) world[_i] = lerp(world[_i], fresh[_i], _k);
        if (_n > 0) robot = mp_robot_joints(world, 5);
        // new rocks: the show's, or at chance for a player with a camera
        var _t = feed.time mod feed.length;
        if (feed.camera > 0)
        {
            planned -= _dt;
            if (planned <= 0) { planned = 1.5; var _s = choose(-1, 1); array_push(rocks, { to: [_s * random_range(4.5, 6), random_range(9, 12), 1.3], left: 1.6, size: 1 }); }
        }
        else
        {
            var _list = mp_robot_rocks();
            for (var _i = 0; _i < array_length(_list); _i++)
            {
                var _at = _list[_i][0] - 1.6, _before = was;
                if ((_t >= _at && _before < _at) || (_at < 0 && frac(clock / 1000) >= 0 && clock <= _dt * 1.5)) array_push(rocks, { to: [_list[_i][1], _list[_i][2], _list[_i][3]], left: _list[_i][0] - _t, size: 1 });
            }
            was = _t;
            if (_t < _dt * 2) was = 0;
        }
        var _j = robot.joints;
        for (var _i = array_length(rocks) - 1; _i >= 0; _i--)
        {
            var _r = rocks[_i];
            _r.left -= _dt;
            var _far = max(_r.left, -0.6);
            _r.at = [_r.to[0] + _far * 5 * sign(_r.to[0] + 0.01), _r.to[1] + _far * 11, _r.to[2] - _far * 16];
            var _done = false;
            for (var _h = 0; _h < 2; _h++)
            {
                // the fist: a little beyond the wrist
                var _a = 5 + _h * 3, _b = 6 + _h * 3;
                var _f = [_j[_b * 4] * 1.25 - _j[_a * 4] * 0.25, _j[_b * 4 + 1] * 1.25 - _j[_a * 4 + 1] * 0.25, _j[_b * 4 + 2] * 1.25 - _j[_a * 4 + 2] * 0.25];
                if (!_done && _r.left < 0.25 && mp3_length(mp3_sub(_f, _r.at)) < 2.3) { blow(mp3_mix(_f, _r.at, 0.6), true); _done = true; }
            }
            if (!_done && _r.left < -0.55) { blow(_r.at, false); _done = true; }
            if (_done) array_delete(rocks, _i, 1);
        }
        boom[3] = max(boom[3] * exp(-_dt * 5.5) - _dt * 0.05, 0);
        shake *= exp(-_dt * 5);
        var _q = clock * 0.16;
        eye = [3.0 * sin(_q + 0.6) + shake * 0.25 * sin(clock * 61), 2.1 + 0.25 * sin(clock * 0.3) + shake * 0.25 * sin(clock * 73), 17.2 - 0.5 * sin(_q)];
        aim = [0, 7.1, 0];
        move_sparks(_dt);
    };

    static lights = function(_w, _h)
    {
        draw_sparks(_h);
        if (array_length(points) == 0 || seen <= 0) return;
        var _p = panel(_w, _h), _l = mediapipe_pose_lines(), _n = MEDIAPIPE_LANDMARK_SIZE, _c = make_colour_rgb(60, 255, 190);
        draw_set_alpha(0.9);
        for (var _i = 0; _i < array_length(_l) - 1; _i += 2)
        {
            var _a = _l[_i] * _n, _b = _l[_i + 1] * _n;
            if (_l[_i] < 11 || _l[_i + 1] < 11) continue;
            mp_line(_p[0] + points[_a] * _p[2], _p[1] + points[_a + 1] * _p[3], _p[0] + points[_b] * _p[2], _p[1] + points[_b + 1] * _p[3], _h * 0.0075, _c);
        }
        for (var _i = 11; _i < 29; _i++)
        {
            if (_i > 16 && _i < 23) continue;
            var _x = _p[0] + points[_i * _n] * _p[2], _y = _p[1] + points[_i * _n + 1] * _p[3];
            mp_dot(_x, _y, _h * 0.020, c_white);
        }
        draw_set_alpha(1);
        panel_edge(_h, make_colour_rgb(255, 190, 120));
    };
    static on_close = function() { if (surface_exists(scene)) surface_free(scene); };
    static before = function(_w, _h)
    {
        var _sw = film ? round(_w * 0.9) : game_wide, _sh = round(_sw * 9 / 16), _d = shd_mp_robot;
        scene = mp_surface(scene, _sw, _sh);
        surface_set_target(scene);
        shader_set(_d);
        mp_uniform(_d, "u_view", 16 / 9, clock, zoom, aside);
        mp_uniform(_d, "u_eye", eye[0], eye[1], eye[2]);
        mp_uniform(_d, "u_aim", aim[0], aim[1], aim[2]);
        shader_set_uniform_f_array(shader_get_uniform(_d, "u_joint"), robot.joints);
        shader_set_uniform_f_array(shader_get_uniform(_d, "u_way"), robot.ways);
        var _list = [];
        for (var _i = 0; _i < 3; _i++)
        {
            if (_i < array_length(rocks)) array_push(_list, rocks[_i].at[0], rocks[_i].at[1], rocks[_i].at[2], rocks[_i].size);
            else array_push(_list, 0, -50, 0, 0);
        }
        shader_set_uniform_f_array(shader_get_uniform(_d, "u_rock"), _list);
        mp_uniform(_d, "u_boom", boom[0], boom[1], boom[2], boom[3]);
        gpu_set_blendenable(false);
        mp_cover(_sw, _sh, -1, film ? 12 : 1);
        gpu_set_blendenable(true);
        shader_reset();
        surface_reset_target();
    };
    game_wide = 640;
    static compose = function(_w, _h)
    {
        draw_surface_stretched(scene, 0, 0, _w, _h);
        panel_draw(_w, _h);
    };
    static autotest_ready = function() { return score >= 2; };
}
