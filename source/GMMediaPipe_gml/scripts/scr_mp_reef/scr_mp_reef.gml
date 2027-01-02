// The page "Another world": MediaPipe says which points of the picture are you. The room around you breaks and falls, and behind it is a reef.

/// A fish of five kinds (0 orange, 1 blue, 2 yellow, 3 silver, 4 a whale) as a vertex buffer: its nose is at +0.5, its tail near -0.7
function mp_fish_make(_kind, _format)
{
    var _b = vertex_create_buffer(), _tall = [0.19, 0.25, 0.30, 0.125, 0.125][_kind], _wide = [0.095, 0.075, 0.060, 0.060, 0.125][_kind], _whale = _kind == 4 ? 255 : 0;
    vertex_begin(_b, _format);
    var _put = function(_b, _x, _y, _z, _nx, _ny, _nz, _s, _h, _fin, _whale)
    {
        vertex_position_3d(_b, _x, _y, _z);
        vertex_normal(_b, _nx, _ny, _nz);
        vertex_colour(_b, make_colour_rgb(_fin, _whale, 0), 1);
        vertex_texcoord(_b, _s, _h);
    };
    var _round = function(_s, _whale)      // how thick the body is along its length
    {
        if (_whale > 0) return power(max(sin(pi * power(_s * 0.97 + 0.03, 0.62)), 0), 0.75) * lerp(1, 0.55, mp_ramp(_s, 0.35, 0.95)) + 0.05 * _s;
        return power(max(sin(pi * power(_s * 0.985 + 0.012, 0.72)), 0), 0.72) * lerp(1, 0.75, mp_ramp(_s, 0.5, 1)) + 0.16 * mp_ramp(_s, 0.75, 1);
    };
    var _n = 30, _m = 20, _ring = [];
    for (var _i = 0; _i <= _n; _i++)
    {
        var _s = _i / _n, _r = _i == 0 ? 0.01 : _round(_s, _whale), _e = _round(min(_s + 0.02, 1), _whale) - _round(max(_s - 0.02, 0), _whale), _row = [];
        for (var _j = 0; _j <= _m; _j++)
        {
            var _a = _j / _m * 360, _cy = dsin(_a), _cz = dcos(_a), _y = _cy * _r * _tall, _z = _cz * _r * _wide;
            if (_whale > 0 && _cy < 0) _y *= 1.15 - 0.3 * _s;
            var _k = mp3_unit([_e / 0.04 * max(_tall, _wide) * 0.9, _cy / _tall * 0.1, _cz / _wide * 0.1]);
            array_push(_row, [0.5 - _s, _y, _z, _k[0], _k[1], _k[2], _s, _cy * (_whale > 0 ? 1 : _r)]);
        }
        array_push(_ring, _row);
    }
    for (var _i = 0; _i < _n; _i++) for (var _j = 0; _j < _m; _j++)
    {
        var _q = [_ring[_i][_j], _ring[_i + 1][_j], _ring[_i][_j + 1], _ring[_i][_j + 1], _ring[_i + 1][_j], _ring[_i + 1][_j + 1]];
        for (var _k = 0; _k < 6; _k++) { var _v = _q[_k]; _put(_b, _v[0], _v[1], _v[2], _v[3], _v[4], _v[5], _v[6], _v[7], 0, _whale); }
    }
    // fins: fans of [along, up, aside, how far out 0..1]
    var _fins;
    if (_kind == 4) _fins = [[[-0.46, 0, 0, 0], [-0.52, 0, 0.05, 0.2], [-0.66, 0.02, 0.22, 1], [-0.60, 0.01, 0.10, 0.6], [-0.58, 0, 0, 0.5], [-0.60, 0.01, -0.10, 0.6], [-0.66, 0.02, -0.22, 1], [-0.52, 0, -0.05, 0.2]],
        [[0.22, -0.05, 0.10, 0], [0.16, -0.09, 0.19, 0.5], [0.04, -0.13, 0.30, 1], [-0.02, -0.14, 0.31, 1], [0.05, -0.10, 0.20, 0.6], [0.12, -0.05, 0.10, 0.1]], [[0.22, -0.05, -0.10, 0], [0.16, -0.09, -0.19, 0.5], [0.04, -0.13, -0.30, 1], [-0.02, -0.14, -0.31, 1], [0.05, -0.10, -0.20, 0.6], [0.12, -0.05, -0.10, 0.1]],
        [[-0.14, 0.07, 0, 0], [-0.18, 0.11, 0, 0.7], [-0.24, 0.12, 0, 1], [-0.25, 0.06, 0, 0]]];
    else
    {
        var _t = _tall * 0.88;
        _fins = [[[-0.44, 0, 0, 0], [-0.50, _t * 0.35, 0, 0.2], [-0.66, _t * 0.85, 0, 0.9], [-0.72, _t * 0.95, 0, 1], [-0.69, _t * 0.5, 0, 0.7], [-0.655, 0, 0, 0.4], [-0.69, -_t * 0.5, 0, 0.7], [-0.72, -_t * 0.95, 0, 1], [-0.66, -_t * 0.85, 0, 0.9], [-0.50, -_t * 0.35, 0, 0.2]],
            [[0.0, _tall * 0.6, 0, 0], [0.24, _tall * 0.80, 0, 0.1], [0.14, _tall * 1.28, 0, 0.9], [0.0, _tall * 1.42, 0, 1], [-0.16, _tall * 1.28, 0, 1], [-0.30, _tall * 1.05, 0, 1], [-0.36, _tall * 0.5, 0, 0.2]],
            [[-0.10, -_tall * 0.6, 0, 0], [0.04, -_tall * 0.80, 0, 0.1], [-0.05, -_tall * 1.30, 0, 1], [-0.18, -_tall * 1.28, 0, 1], [-0.30, -_tall * 0.95, 0, 1], [-0.34, -_tall * 0.45, 0, 0.2]],
            [[0.20, -_tall * 0.12, _wide * 0.9, 0], [0.13, _tall * 0.10, _wide * 1.9, 0.7], [0.03, -_tall * 0.10, _wide * 2.4, 1], [0.05, -_tall * 0.42, _wide * 1.9, 0.9], [0.14, -_tall * 0.35, _wide * 1.1, 0.3]],
            [[0.20, -_tall * 0.12, -_wide * 0.9, 0], [0.13, _tall * 0.10, -_wide * 1.9, 0.7], [0.03, -_tall * 0.10, -_wide * 2.4, 1], [0.05, -_tall * 0.42, -_wide * 1.9, 0.9], [0.14, -_tall * 0.35, -_wide * 1.1, 0.3]]];
    }
    for (var _i = 0; _i < array_length(_fins); _i++)
    {
        var _f = _fins[_i], _a = _f[0], _c = array_length(_f), _w = mp3_unit(mp3_cross(mp3_sub(_f[1], _a), mp3_sub(_f[_c - 2], _a)));
        for (var _j = 1; _j < _c - (_i == 0 ? 0 : 1); _j++)
        {
            var _q = [_a, _f[_j], _f[_j + 1 < _c ? _j + 1 : 1]];
            for (var _k = 0; _k < 3; _k++) { var _v = _q[_k]; _put(_b, _v[0], _v[1], _v[2], _w[0], _w[1], _w[2], 0.5 - _v[0], _v[3], 255, _whale); }
        }
    }
    vertex_end(_b);
    vertex_freeze(_b);
    return _b;
}

/// The drawn player looks about her, touches a fish, waves at the whale (12 seconds)
function mp_act_reef(_p, _t)
{
    static _right = [[0, [-1.5, -3.6, 1.6, 0]], [0.5, [-1.7, -2.9, 2.2, 0.5]], [1.2, [-2.3, -2.0, 1.9, 1]], [2.2, [-2.35, -1.9, 1.9, 1]], [3.3, [-2.0, -2.9, 2.0, 0.6]], [4.5, [-2.1, -2.7, 2.0, 0.6]], [5.6, [-2.35, -1.4, 1.8, 1]], [9.0, [-2.35, -1.4, 1.8, 1]], [10.2, [-1.9, -2.9, 2.0, 0.5]], [12, [-1.5, -3.6, 1.6, 0]]];
    static _left = [[0, [1.5, -3.6, 1.6, 0]], [0.6, [1.7, -2.9, 2.2, 0.5]], [1.3, [2.3, -2.1, 1.9, 1]], [2.3, [2.35, -2.0, 1.9, 1]], [3.2, [2.1, -2.5, 2.4, 0.3]], [4.6, [2.15, -2.4, 2.4, 0.3]], [5.8, [1.8, -3.1, 2.0, 0.4]], [10.5, [1.8, -3.0, 2.0, 0.4]], [12, [1.5, -3.6, 1.6, 0]]];
    var _wave = mp_ramp(_t, 5.6, 6.0) * (1 - mp_ramp(_t, 8.8, 9.4)) * sin(_t * 9);
    for (var _i = 0; _i < 2; _i++)
    {
        var _h = _i == 0 ? _p.right : _p.left, _s = _i == 0 ? 1 : -1, _k = mp_keys(_i == 0 ? _right : _left, _t);
        _h.wrist = [_k[0] + (_i == 0 ? _wave * 0.10 : 0), _k[1] + 0.05 * sin(_t * 1.7 + _i), _k[2]];
        _h.up = mp3_unit([-_s * (0.35 + 0.25 * _k[3]) + (_i == 0 ? _wave * 0.42 : 0), lerp(0.35, 1, _k[3]), lerp(0.55, 0, _k[3])]);
        _h.palm = mp3_unit([_s * 0.2, lerp(0.9, 0.1, _k[3]), 1]);
        _h.pole = [-_s * 0.9, -0.8, -0.2];
        _h.shape = mp_hand_shape("open");
    }
    var _wow = mp_ramp(_t, 0.5, 1.1) * (1 - mp_ramp(_t, 2.6, 3.4)), _see = mp_ramp(_t, 5.0, 5.8) * (1 - mp_ramp(_t, 9.4, 10.4));
    _p.yaw = -24 * mp_ramp(_t, 0.7, 1.4) + 46 * mp_ramp(_t, 2.2, 3.2) - 40 * mp_ramp(_t, 4.8, 5.6) + 30 * mp_ramp(_t, 5.8, 8.6) - 12 * mp_ramp(_t, 9.6, 11);
    _p.pitch = -11 * _wow - 7 * _see;
    _p.roll = 3 * sin(_t * 1.1);
    _p.gaze = [_p.yaw * 0.011, 0.20 * _wow + 0.14 * _see];
    _p.smile = 0.55 + 0.35 * mp_ramp(_t, 2.4, 3.2);
    _p.open = 0.12 + 0.50 * _wow + 0.35 * _see;
    _p.brows = 0.25 + 0.6 * max(_wow, _see);
    _p.shut_left = mp_ramp(_t, 0.14, 0.2) * (1 - mp_ramp(_t, 0.26, 0.34)) + mp_ramp(_t, 4.6, 4.66) * (1 - mp_ramp(_t, 4.72, 4.8));
    _p.shut_right = _p.shut_left;
    _p.at = [0.07 * sin(_t * 0.8), 0.05 * sin(_t * 1.3), 0];
    _p.lean = 2 * sin(_t * 0.8);
}

function MpPageReef() : MpShowPage(MediaPipeTask.ImageSegmenter, "selfie_segmenter.tflite", __mp_default_options(), mp_act_reef, 12) constructor
{
    hint = "Press anywhere: the room falls away, or comes back.";
    mask = -1;
    scene = -1;
    open = true;            // is the room to fall?
    gone = 0;               // seconds since it began
    vertex_format_begin();
    vertex_format_add_position_3d();
    vertex_format_add_normal();
    vertex_format_add_colour();
    vertex_format_add_texcoord();
    format = vertex_format_end();
    mesh = [];
    for (var _i = 0; _i < 5; _i++) array_push(mesh, mp_fish_make(_i, format));
    fish = [];
    bubbles = [];
    // one school swims round the player, others cross the water
    for (var _i = 0; _i < 26; _i++) array_push(fish, { kind: 0, way: 0, late: random_range(-0.55, 0.55) + (_i mod 2) * 3.14, a: random_range(-0.5, 0.5), b: random_range(-0.45, 0.45), size: random_range(0.50, 0.72), beat: random(6), at: [0, 0, 0], to: [1, 0, 0] });
    for (var _i = 0; _i < 16; _i++) array_push(fish, { kind: 1, way: 1, late: random_range(-1.6, 1.6), a: random_range(-1.1, 1.1), b: random_range(-1.0, 1.0), size: random_range(0.65, 0.95), beat: random(6), at: [0, 0, 0], to: [1, 0, 0] });
    for (var _i = 0; _i < 14; _i++) array_push(fish, { kind: 2, way: 2, late: random_range(-1.4, 1.4), a: random_range(-0.9, 0.9), b: random_range(-0.9, 0.9), size: random_range(0.55, 0.80), beat: random(6), at: [0, 0, 0], to: [-1, 0, 0] });
    for (var _i = 0; _i < 90; _i++) array_push(fish, { kind: 3, way: 3, late: random_range(-2.6, 2.6), a: random_range(-1.3, 1.3) * random(1), b: random_range(-1.3, 1.3), size: random_range(0.40, 0.55), beat: random(6), at: [0, 0, 0], to: [1, 0, 0] });
    for (var _i = 0; _i < 3; _i++) array_push(fish, { kind: [1, 0, 2][_i], way: 4, late: _i * 1.15, a: _i * 0.5 - 0.6, b: 0, size: [0.85, 0.62, 0.75][_i], beat: random(6), at: [0, 0, 0], to: [1, 0, 0] });
    array_push(fish, { kind: 4, way: 5, late: 0, a: 0, b: 0, size: 8.5, beat: 0, at: [0, 0, 0], to: [1, 0, 0] });

    static where = function(_f, _t)
    {
        var _u = _t + _f.late;
        switch (_f.way)
        {
            case 0: { var _a = _u * 1.05 + _f.late * 0.2; return [cos(_a) * (3.3 + _f.a), -0.95 + _f.b - 0.95 * sin(_a + 0.15), sin(_a) * (2.6 + _f.a)]; }
            case 1: { var _x = frac(_u / 17 + 0.24) * 26 - 13; return [_x, 0.9 + _f.a + 0.6 * sin(_x * 0.5), -4.5 + _f.b * 1.6]; }
            case 2: { var _x = 13 - frac(_u / 15 + 0.42) * 26; return [_x, -1.9 + _f.a + 0.5 * sin(_x * 0.6), -3.4 + _f.b * 1.5]; }
            case 3: { var _x = frac(_u / 20 + 0.30) * 34 - 17; return [_x, 2.0 + _f.a + 1.1 * sin(_x * 0.35 + 1), -9 + _f.b * 2 + 2 * cos(_x * 0.3)]; }
            case 4: { var _x = frac(_u / 9 + 0.55) * 16 - 8; return [_x, -2.1 + _f.a + 0.35 * sin(_x * 0.9), 2.9]; }
        }
        var _x = frac(_u / 26 + 0.985) * 52 - 17.5;
        return [_x, 1.5 + 0.5 * sin(_x * 0.16), -10.5];
    };
    static on_result = function(_info) { mask = mediapipe_result_mask_surface(_info.result, _info.mask_count - 1, mask); };
    static on_close = function()
    {
        if (surface_exists(mask)) surface_free(mask);
        if (surface_exists(scene)) surface_free(scene);
        for (var _i = 0; _i < 5; _i++) vertex_delete_buffer(mesh[_i]);
        vertex_format_delete(format);
    };
    static simulate = function(_dt)
    {
        if (!film && !global.mp_autotest && mouse_check_button_pressed(mb_left)) open = !open;
        if (surface_exists(mask) && clock > 0.15) gone = clamp(gone + (open ? _dt : -_dt * 1.4), 0, 3);
        for (var _i = 0; _i < array_length(fish); _i++)
        {
            var _f = fish[_i], _a = where(_f, clock), _b = where(_f, clock + 0.05);
            _f.at = _a;
            if (_b[0] - _a[0] > -5 && _b[0] - _a[0] < 5) _f.to = mp3_unit(mp3_mix(_f.to, mp3_unit(mp3_sub(_b, _a)), clock <= _dt * 2 ? 1 : 1 - exp(-_dt * 9)));
            _f.beat += _dt * (_f.kind == 4 ? 2.1 : 13 - _f.size * 4);
        }
        if (random(1) < _dt * 16) array_push(bubbles, { px: random(1.78), py: 1.05, size: random_range(0.004, 0.014), beat: random(6), vy: random_range(0.18, 0.42) });
        for (var _i = array_length(bubbles) - 1; _i >= 0; _i--)
        {
            var _b = bubbles[_i];
            _b.py -= _b.vy * _dt;
            _b.px += 0.03 * sin(clock * 3 + _b.beat) * _dt * 3;
            if (_b.py < -0.05) array_delete(bubbles, _i, 1);
        }
    };
    game_wide = 640;
    static before = function(_w, _h)
    {
        var _sw = film ? round(_w * 0.9) : game_wide, _sh = round(_sw * 9 / 16), _d = shd_mp_reef, _v = feed.view;
        scene = mp_surface(scene, _sw, _sh);
        surface_set_target(scene);
        shader_set(_d);
        mp_uniform(_d, "u_view", 16 / 9, clock, _v.zoom);
        mp_uniform(_d, "u_eye", 0.35 * sin(clock * 0.25), _v.eye[1], _v.eye[2]);
        mp_uniform(_d, "u_aim", _v.aim[0], _v.aim[1], _v.aim[2]);
        gpu_set_blendenable(false);
        mp_cover(_sw, _sh, -1, film ? 10 : 1);
        gpu_set_blendenable(true);
        shader_reset();
        surface_reset_target();
    };
    static draw_fish = function(_w, _h, _front)
    {
        var _sh = shd_mp_fish, _v = feed.view;
        shader_set(_sh);
        gpu_push_state();
        gpu_set_ztestenable(true);
        gpu_set_zwriteenable(true);
        gpu_set_cullmode(cull_noculling);
        gpu_set_blendenable(false);
        mp_uniform(_sh, "u_cam", _v.eye[0], _v.eye[1], _v.eye[2], _v.zoom);
        mp_uniform(_sh, "u_size", _w, _h, arctan2(_v.eye[1] - _v.aim[1], _v.eye[2] - _v.aim[2]), clock);
        var _at = shader_get_uniform(_sh, "u_at"), _to = shader_get_uniform(_sh, "u_to"), _fin = shader_get_uniform(_sh, "u_fin"), _look = shader_get_uniform(_sh, "u_look");
        for (var _i = 0; _i < array_length(fish); _i++)
        {
            var _f = fish[_i];
            if ((_f.at[2] > 0.4) != _front) continue;
            shader_set_uniform_f(_at, _f.at[0], _f.at[1], _f.at[2], _f.size);
            shader_set_uniform_f(_to, _f.to[0], _f.to[1], _f.to[2], _f.kind == 4 ? 0.10 : 0.13);
            shader_set_uniform_f(_fin, _f.kind, _f.beat, 0.25 * _f.to[2] * (_f.way == 0 ? 1 : 0), 0);
            shader_set_uniform_f(_look, _f.kind, clock, _v.eye[2], 0);
            vertex_submit(mesh[_f.kind], pr_trianglelist, -1);
        }
        gpu_pop_state();
        shader_reset();
    };
    static compose = function(_w, _h)
    {
        if (!surface_exists(mask) || gone <= 0) { draw_surface_stretched(picture, 0, 0, _w, _h); return; }
        draw_surface_stretched(scene, 0, 0, _w, _h);
        draw_fish(_w, _h, false);
        // the tiles of the room, those around the player first
        var _sh = shd_mp_cut, _tex = surface_get_texture(picture), _nx = 16, _ny = 9;
        shader_set(_sh);
        texture_set_stage(shader_get_sampler_index(_sh, "u_mask"), surface_get_texture(mask));
        gpu_set_tex_filter(true);
        if (gone < 2.9) for (var _j = 0; _j < _ny; _j++) for (var _i = 0; _i < _nx; _i++)
        {
            var _cx = (_i + 0.5) / _nx, _cy = (_j + 0.5) / _ny, _r = frac(abs(sin(_i * 12.9898 + _j * 78.233)) * 437.585), _q = frac(_r * 17.3);
            var _u = max(gone - 0.9 * point_distance((_cx - 0.5) * 1.78, _cy, 0, 0.45) - 0.22 * _r, 0), _e = min(_u * 3, 1);
            var _x = (_cx + (_cx - 0.5) * 0.30 * _u) * _w, _y = (_cy - 0.16 * _u + 1.05 * _u * _u) * _h;
            if (_y > _h * 1.2) continue;
            var _a = (_r - 0.5) * 190 * _u, _flip = dcos(_q * 420 * _u), _s = 1 - 0.10 * _e, _hw = _w / _nx * 0.5 * _s * _flip, _hh = _h / _ny * 0.5 * _s, _c = dcos(_a), _d = dsin(_a), _u0 = _i / _nx, _v0 = _j / _ny;
            mp_uniform(_sh, "u_view", 1, clock, _e, lerp(1, 0.62 + 0.38 * abs(_flip), _e));
            mp_uniform(_sh, "u_tile", _u0, _v0, 1 / _nx, 1 / _ny);
            draw_primitive_begin_texture(pr_trianglestrip, _tex);
            draw_vertex_texture(_x - _hw * _c - _hh * _d, _y + _hw * _d - _hh * _c, _u0, _v0);
            draw_vertex_texture(_x + _hw * _c - _hh * _d, _y - _hw * _d - _hh * _c, _u0 + 1 / _nx, _v0);
            draw_vertex_texture(_x - _hw * _c + _hh * _d, _y + _hw * _d + _hh * _c, _u0, _v0 + 1 / _ny);
            draw_vertex_texture(_x + _hw * _c + _hh * _d, _y - _hw * _d + _hh * _c, _u0 + 1 / _nx, _v0 + 1 / _ny);
            draw_primitive_end();
        }
        mp_uniform(_sh, "u_view", 0, clock, mp_ramp(gone, 0.1, 1.0), 1);
        mp_cover(_w, _h, _tex);
        shader_reset();
        draw_clear_depth(1);
        draw_fish(_w, _h, true);
    };
    static lights = function(_w, _h)
    {
        draw_set_alpha(mp_ramp(gone, 0.6, 1.4) * 0.5);
        for (var _i = 0; _i < array_length(bubbles); _i++)
        {
            var _b = bubbles[_i], _r = _b.size * _h, _x = _b.px * _h, _y = _b.py * _h, _c = make_colour_rgb(120, 210, 220);
            for (var _k = 0; _k < 16; _k++) mp_line(_x + lengthdir_x(_r, _k * 22.5), _y + lengthdir_y(_r, _k * 22.5), _x + lengthdir_x(_r, _k * 22.5 + 22.5), _y + lengthdir_y(_r, _k * 22.5 + 22.5), max(_r * 0.3, 1.5), _c);
            mp_line(_x - _r * 0.45, _y - _r * 0.35, _x - _r * 0.25, _y - _r * 0.55, max(_r * 0.4, 1.5), c_white);
        }
        draw_set_alpha(1);
    };
    static autotest_ready = function() { return gone > 2; };
}
