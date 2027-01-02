// The page "Living things": everything that MediaPipe's object detector finds on the table gets eyes, a mouth and arms, and dances. They all look
// at the firefly.

/// The pretend camera: things on a table, worked out by shd_mp_things
function MpTableFeed() : MpFeed(spr_mp_dogs) constructor
{
    // where each thing stands: [x, z, turn], 60 = not there
    places = [[0, -0.36, 0], [-2.35, 2.35, 0.3], [60, 0, 0], [60, 0, 0], [-3.05, -0.85, 0.25], [3.5, -1.45, 0], [60, 0, 0], [60, 0, 0]];
    static paint = function()
    {
        var _sh = shd_mp_things, _list = [];
        for (var _i = 0; _i < 8; _i++) array_push(_list, places[_i][0], 0, places[_i][1], places[_i][2]);
        shader_set(_sh);
        mp_uniform(_sh, "u_view", width / height, time, 2.8);
        mp_uniform(_sh, "u_eye", 0.35 * sin(time * 0.35), 5.0 + 0.2 * sin(time * 0.27), 11, 1);
        mp_uniform(_sh, "u_aim", 0.1, 1.0, 0);
        shader_set_uniform_f_array(shader_get_uniform(_sh, "u_place"), _list);
        gpu_set_blendenable(false);
        mp_cover(width, height, -1, width > 1000 ? 8 : 1);
        gpu_set_blendenable(true);
        shader_reset();
    };
}
function __mp_thing_options()
{
    var _o = new MediaPipeOptions();
    _o.max_results = 8;
    _o.min_detection_confidence = 0.25;
    return _o;
}

function MpPageThings() : MpShowPage(MediaPipeTask.ObjectDetector, "efficientdet_lite2_int8.tflite", __mp_thing_options(), undefined, 12) constructor
{
    var _w = feed.paint_w, _h = feed.paint_h;
    feed = new MpTableFeed();
    feed.paint_w = _w;
    feed.paint_h = _h;
    hint = "Hold things in front of the camera. They look at the firefly: it follows your finger or the mouse.";
    alive = [];             // [{ x1, y1, x2, y2, seen, awake, beat, wide }] in heights of the picture
    fly = { px: 0.9, py: 0.2, way: [] };
    boxes = [];

    static on_result = function(_info)
    {
        boxes = [];
        for (var _i = 0; _i < _info.item_count; _i++)
        {
            var _b = mediapipe_result_array(_info.result, MediaPipeData.Box, _i), _c = mediapipe_result_get_category(_info.result, MediaPipeCategoryKind.Object, _i, 0).category_name;
            if (_c == "dining table" || _c == "person" || _c == "tv" || _c == "bed") continue;
            var _p = mediapipe_orient([_b[0], _b[1], _b[0] + _b[2], _b[1] + _b[3]], _info.rotation, _info.mirrored, 2);
            var _m = spot([min(_p[0], _p[2]), min(_p[1], _p[3]), 0, 0, 0], 0), _n = spot([max(_p[0], _p[2]), max(_p[1], _p[3]), 0, 0, 0], 0);
            array_push(boxes, { x1: _m[0], y1: _m[1], x2: _n[0], y2: _n[1], score: _b[4], used: false, kind: _c });
        }
    };
    /// How much of the one box lies in the other
    static shared = function(_a, _b)
    {
        var _w = min(_a.x2, _b.x2) - max(_a.x1, _b.x1), _h = min(_a.y2, _b.y2) - max(_a.y1, _b.y1);
        if (_w <= 0 || _h <= 0) return 0;
        return _w * _h / min((_a.x2 - _a.x1) * (_a.y2 - _a.y1), (_b.x2 - _b.x1) * (_b.y2 - _b.y1));
    };
    static simulate = function(_dt)
    {
        var _k = 1 - exp(-_dt * 10);
        for (var _i = array_length(alive) - 1; _i >= 0; _i--)
        {
            var _a = alive[_i], _best = undefined, _most = 0.45;
            _a.seen -= _dt;
            for (var _j = 0; _j < array_length(boxes); _j++) { var _s = boxes[_j].used ? 0 : shared(_a, boxes[_j]); if (_s > _most) { _most = _s; _best = boxes[_j]; } }
            if (_best != undefined)
            {
                _best.used = true;
                _a.x1 = lerp(_a.x1, _best.x1, _k);
                _a.y1 = lerp(_a.y1, _best.y1, _k);
                _a.x2 = lerp(_a.x2, _best.x2, _k);
                _a.y2 = lerp(_a.y2, _best.y2, _k);
                _a.seen = 5;
            }
            _a.age += _dt;
            _a.awake = clamp(_a.awake + (_a.seen > 0 && _a.age > 0.25 ? _dt * 2.2 : -_dt * 3), 0, 1);
            if (_a.seen <= 0 && _a.awake <= 0) array_delete(alive, _i, 1);
        }
        for (var _j = 0; _j < array_length(boxes); _j++)
        {
            var _b = boxes[_j], _new = !_b.used;
            for (var _i = 0; _i < array_length(alive) && _new; _i++) if (shared(alive[_i], _b) > 0.45) _new = false;
            if (_new && (_b.x2 - _b.x1) < 0.9) array_push(alive, { x1: _b.x1, y1: _b.y1, x2: _b.x2, y2: _b.y2, seen: 1.5, age: 0, awake: 0, beat: array_length(alive) * 1.9, kind: _b.kind });
            _b.used = false;
        }
        // the firefly
        var _t = clock, _x = 16 / 18 + 0.62 * sin(_t * 0.9 + 0.5) + 0.10 * sin(_t * 2.7), _y = 0.34 + 0.20 * sin(_t * 1.37 + 1) + 0.05 * cos(_t * 3.9);
        if (!film && !global.mp_autotest) { _x = (device_mouse_x_to_gui(0) / display_get_gui_height() - 0.86) / 1.24 + 0.80; _y = (device_mouse_y_to_gui(0) / display_get_gui_height() - 0.5) / 1.24 + 0.5; }
        fly.px = lerp(fly.px, _x, 1 - exp(-_dt * 8));
        fly.py = lerp(fly.py, _y, 1 - exp(-_dt * 8));
        if (random(1) < _dt * 40) spark(fly.px, fly.py, random_range(-0.06, 0.06), random_range(-0.02, 0.10), random_range(0.5, 1.2), random_range(0.002, 0.005), make_colour_rgb(255, 225, 110), 0.06);
        move_sparks(_dt);
    };
    /// Where a point of the picture goes to when the things dance
    static dance = function(_x, _y)
    {
        var _dx = 0, _dy = 0;
        for (var _i = 0; _i < array_length(alive); _i++)
        {
            var _a = alive[_i], _w = _a.x2 - _a.x1, _h = _a.y2 - _a.y1, _cx = (_a.x1 + _a.x2) / 2, _t = clock * 7.0 + _a.beat;
            var _in = mp_soft(clamp(1.35 - abs(_x - _cx) / (_w * 0.5) * 0.85, 0, 1)) * mp_soft(clamp((_y - _a.y1 + _h * 0.45) / (_h * 0.45), 0, 1)) * mp_soft(clamp((_a.y2 + _h * 0.10 - _y) / (_h * 0.12), 0, 1)) * mp_soft(_a.awake);
            if (_in <= 0) continue;
            var _up = clamp((_a.y2 - _y) / _h, 0, 1.3), _s = 0.10 * sin(_t);
            _dy -= _in * _up * _h * _s;
            _dx += _in * ((_x - _cx) * -_s * 0.8 + _up * _up * 0.10 * _h * sin(_t * 0.5));
        }
        return [_x + _dx, _y + _dy];
    };
    static near = function(_h) { var _s = 1.24; return matrix_build(0.80 * _h * (1 - _s) + 0.06 * _h, 0.50 * _h * (1 - _s), 0, 0, 0, 0, _s, _s, 1); };
    static compose = function(_w, _h)
    {
        // nearer to the middle; the picture is a net that can be pulled
        matrix_set(matrix_world, near(_h));
        var _nx = 64, _ny = 36, _tex = surface_get_texture(picture), _net = [];
        for (var _j = 0; _j <= _ny; _j++) for (var _i = 0; _i <= _nx; _i++)
        {
            var _p = dance(_i / _nx * 16 / 9, _j / _ny);
            array_push(_net, _p[0] * _h, _p[1] * _h);
        }
        for (var _j = 0; _j < _ny; _j++)
        {
            draw_primitive_begin_texture(pr_trianglestrip, _tex);
            for (var _i = 0; _i <= _nx; _i++)
            {
                var _a = (_j * (_nx + 1) + _i) * 2, _b = _a + (_nx + 1) * 2;
                draw_vertex_texture(_net[_a], _net[_a + 1], _i / _nx, _j / _ny);
                draw_vertex_texture(_net[_b], _net[_b + 1], _i / _nx, (_j + 1) / _ny);
            }
            draw_primitive_end();
        }
        for (var _i = 0; _i < array_length(alive); _i++) if (alive[_i].awake > 0.01) draw_life(alive[_i], _h);
        matrix_set(matrix_world, matrix_build_identity());
    };
    /// A disc with a soft edge, lighter above than below
    static disc = function(_x, _y, _rx, _ry, _top, _low)
    {
        draw_primitive_begin(pr_trianglestrip);
        var _n = 40;
        for (var _i = 0; _i <= _n; _i++)
        {
            var _a = _i / _n * 180, _cx = lengthdir_x(_rx, _a), _cy = lengthdir_y(_ry, _a);
            // from the top to the bottom
            var _q = 90 - _a, _qx = dcos(_q) * _rx, _qy = -dsin(_q) * _ry, _c = merge_colour(_top, _low, _i / _n);
            draw_vertex_colour(_x - _qx, _y + _qy, _c, draw_get_alpha());
            draw_vertex_colour(_x + _qx, _y + _qy, _c, draw_get_alpha());
        }
        draw_primitive_end();
    };
    /// A curved limb from one point to another
    static limb = function(_x1, _y1, _bx, _by, _x2, _y2, _width, _colour)
    {
        draw_primitive_begin(pr_trianglestrip);
        for (var _i = 0; _i <= 20; _i++)
        {
            var _k = _i / 20, _m = 1 - _k, _x = _m * _m * _x1 + 2 * _m * _k * _bx + _k * _k * _x2, _y = _m * _m * _y1 + 2 * _m * _k * _by + _k * _k * _y2;
            var _a = point_direction(0, 0, _m * (_bx - _x1) + _k * (_x2 - _bx), _m * (_by - _y1) + _k * (_y2 - _by)) + 90, _ox = lengthdir_x(_width / 2, _a), _oy = lengthdir_y(_width / 2, _a);
            draw_vertex_colour(_x + _ox, _y + _oy, merge_colour(_colour, c_white, 0.28), 1);
            draw_vertex_colour(_x - _ox, _y - _oy, _colour, 1);
        }
        draw_primitive_end();
    };
    static draw_life = function(_a, _h)
    {
        var _w = _a.x2 - _a.x1, _t = _a.y2 - _a.y1, _cx = (_a.x1 + _a.x2) / 2, _grow = _a.awake < 1 ? 1 - power(1 - _a.awake, 3) * dcos(_a.awake * 540) : 1;
        var _flat = _w > _t * 1.15, _r = clamp(min(_w * 0.18, _t * 0.14), 0.022, 0.052) * _h * _grow, _ey = _a.y1 + _t * (_flat ? 0.42 : (_t > _w * 1.17 ? 0.28 : 0.38)), _c = dance(_cx, _ey), _x = _c[0] * _h, _y = _c[1] * _h;
        var _beat = clock * 7 + _a.beat, _dark = make_colour_rgb(38, 26, 30), _shut = max(0, 1 - abs(frac(clock * 0.31 + _a.beat * 0.37) - 0.5) * 30);
        // arms with white gloves
        for (var _s = -1; _s <= 1; _s += 2)
        {
            var _p = dance(_cx + _s * _w * 0.40, _a.y1 + _t * 0.58), _len = clamp(_w * 0.42, 0.055, 0.115) * _h * _grow, _sx = _p[0] * _h, _sy = _p[1] * _h;
            var _up = 20 + 38 * sin(_beat * 0.5 + _s * 0.9 + _a.beat), _gx = _sx + _s * _len * dcos(_up), _gy = _sy - _len * dsin(_up) - _len * 0.25, _g = _r * 0.48;
            limb(_sx, _sy, _sx + _s * _len * 0.75, _sy + _len * 0.35, _gx, _gy, _h * 0.011 * _grow, _dark);
            for (var _f = -1; _f <= 1; _f++) { var _fa = 90 - _s * 32 + _f * 36 + _s * _up * 0.3; limb(_gx, _gy, _gx, _gy, _gx + lengthdir_x(_g * 1.75, _fa), _gy + lengthdir_y(_g * 1.75, _fa), _g * 0.72, make_colour_rgb(205, 208, 222)); disc(_gx + lengthdir_x(_g * 1.75, _fa), _gy + lengthdir_y(_g * 1.75, _fa), _g * 0.36, _g * 0.36, c_white, make_colour_rgb(215, 216, 228)); }
            disc(_gx, _gy, _g, _g, c_white, make_colour_rgb(200, 203, 220));
        }
        // eyes
        for (var _s = -1; _s <= 1; _s += 2)
        {
            var _ex = _x + _s * _r * 1.06, _d = point_direction(_ex, _y, fly.px * _h, fly.py * _h), _far = min(point_distance(_ex, _y, fly.px * _h, fly.py * _h) / (_h * 0.25), 1) * _r * 0.44, _open = 1 - 0.93 * _shut;
            draw_set_alpha(0.25);
            disc(_ex, _y + _r * 0.12, _r * 1.13, _r * 1.15 * _open + 1, c_black, c_black);
            draw_set_alpha(1);
            disc(_ex, _y, _r * 1.06, _r * 1.10 * _open + 1, _dark, _dark);
            if (_open > 0.2) disc(_ex, _y, _r, _r * 1.04 * _open, c_white, make_colour_rgb(214, 222, 238));
            if (_open > 0.4)
            {
                var _px = _ex + lengthdir_x(_far, _d), _py = _y + lengthdir_y(_far, _d) * _open;
                disc(_px, _py, _r * 0.52, _r * 0.54 * _open, make_colour_rgb(70, 42, 30), make_colour_rgb(150, 92, 50));
                disc(_px, _py, _r * 0.33, _r * 0.34 * _open, c_black, c_black);
                disc(_px - _r * 0.16, _py - _r * 0.20, _r * 0.15, _r * 0.15, c_white, c_white);
                disc(_px + _r * 0.16, _py + _r * 0.18, _r * 0.07, _r * 0.07, c_white, c_white);
            }
        }
        // a mouth that laughs in time
        var _mw = _r * 1.05, _mo = _r * (0.55 + 0.35 * sin(_beat)), _my = _y + _r * 1.38;
        for (var _pass = 0; _pass < 2; _pass++)
        {
            var _e = _pass == 0 ? _r * 0.10 : 0;
            draw_primitive_begin(pr_trianglestrip);
            for (var _i = 0; _i <= 24; _i++)
            {
                var _k = _i / 12 - 1, _q = sqrt(max(1 - _k * _k, 0)), _top = _my - _k * _k * _r * -0.0 + _q * _r * 0.10, _xx = _x + _k * (_mw + _e), _c1 = _pass == 0 ? _dark : make_colour_rgb(120, 20, 34);
                draw_vertex_colour(_xx, _top - _e, _c1, 1);
                draw_vertex_colour(_xx, _top + _q * _mo + _e, _pass == 0 ? _dark : make_colour_rgb(235, 90, 110), 1);
            }
            draw_primitive_end();
        }
    };
    static lights = function(_w, _h)
    {
        matrix_set(matrix_world, near(_h));
        draw_sparks(_h);
        // the corners of the boxes that the detector gives, while a thing wakes up
        for (var _i = 0; _i < array_length(alive); _i++)
        {
            var _a = alive[_i], _k = mp_ramp(_a.age, 0, 0.12) * (1 - mp_ramp(_a.age, 0.9, 1.5)), _l = min(_a.x2 - _a.x1, _a.y2 - _a.y1) * 0.25 * _h;
            if (_k <= 0) continue;
            draw_set_alpha(_k);
            for (var _c = 0; _c < 4; _c++)
            {
                var _x = (_c mod 2 == 0 ? _a.x1 : _a.x2) * _h, _y = (_c < 2 ? _a.y1 : _a.y2) * _h, _sx = _c mod 2 == 0 ? 1 : -1, _sy = _c < 2 ? 1 : -1, _col = make_colour_rgb(80, 255, 210);
                mp_line(_x, _y, _x + _sx * _l, _y, _h * 0.008, _col);
                mp_line(_x, _y, _x, _y + _sy * _l, _h * 0.008, _col);
            }
        }
        draw_set_alpha(1);
        var _x = fly.px * _h, _y = fly.py * _h, _b = 0.8 + 0.2 * sin(clock * 11);
        mp_dot(_x, _y, _h * 0.075 * _b, make_colour_rgb(255, 200, 70));
        mp_dot(_x, _y, _h * 0.028, c_white);
        matrix_set(matrix_world, matrix_build_identity());
    };
    static autotest_ready = function() { return array_length(alive) >= 2 && alive[0].awake >= 1; };
}
