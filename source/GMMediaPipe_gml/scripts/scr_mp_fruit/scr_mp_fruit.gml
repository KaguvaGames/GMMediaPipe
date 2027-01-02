// The page "Fruit cutter": the tips of your index fingers are blades. Fruit flies up, cut it.

/// The drawn player (12 seconds): where the tip of each index finger goes, in the player's own units
function mp_act_fruit(_p, _t)
{
    static _right = [[0, [-2.5, 0.6]], [0.32, [-0.9, -0.9]], [0.7, [-1.2, -1.2]], [1.0, [-2.9, -0.9]], [1.3, [-2.3, 0.5]], [1.75, [-2.2, 0.8]], [2.1, [-0.6, -1.6]], [2.6, [-1.5, -1.9]], [3.1, [-3.0, 0.2]], [3.5, [-2.8, 0.5]], [3.9, [-0.9, -0.7]], [4.5, [-1.5, -1.1]], [4.9, [-2.9, 0.3]], [5.3, [-2.6, 0.9]], [5.9, [-2.6, 0.9]], [6.25, [-0.7, -1.5]], [6.8, [-1.6, -1.9]], [7.15, [-3.0, 0.0]], [7.5, [-2.5, 0.6]], [7.85, [-0.8, -0.8]], [8.3, [-1.4, -1.4]], [8.65, [-3.0, 0.1]], [9.1, [-2.6, 0.8]], [9.45, [-0.8, -1.3]], [10, [-1.6, -1.0]], [10.4, [-2.9, 0.1]], [11, [-2.6, 0.5]], [12, [-2.5, 0.6]]];
    static _left = [[0, [2.3, -0.9]], [0.55, [2.3, -1.3]], [0.85, [2.9, 0.2]], [1.2, [2.7, 0.7]], [1.55, [0.9, -0.9]], [2.1, [1.5, -1.5]], [2.5, [3.0, 0.0]], [2.85, [2.5, 0.8]], [3.2, [0.7, -1.3]], [3.9, [1.5, -1.7]], [4.25, [3.0, -0.2]], [4.6, [2.6, 0.7]], [5.0, [0.9, -0.9]], [5.5, [1.3, -1.6]], [5.9, [2.6, 0.9]], [6.25, [0.7, -1.5]], [6.9, [1.5, -1.7]], [7.3, [3.0, 0.1]], [7.9, [2.6, 0.7]], [8.25, [0.8, -1.1]], [8.8, [1.5, -1.7]], [9.2, [3.0, 0.0]], [9.7, [2.6, 0.8]], [10.05, [0.8, -1.0]], [10.8, [1.8, -1.0]], [12, [2.3, -0.9]]];
    for (var _i = 0; _i < 2; _i++)
    {
        var _h = _i == 0 ? _p.right : _p.left, _s = _i == 0 ? 1 : -1, _k = mp_keys(_i == 0 ? _right : _left, _t);
        var _up = mp3_unit([-_s * (0.10 + 0.10 * (_k[1] + 1)) + 0.16 * (_k[0] + _s * 1.9), 1, 0.05]);
        _h.up = _up;
        _h.palm = [_s * 0.15, 0.05, 1];
        _h.shape = mp_hand_shape("point");
        _h.wrist = [_k[0] - _up[0] * 1.55, _k[1] * 0.68 + 0.05 - _up[1] * 1.55, 2.6];
        _h.pole = [-_s * 0.9, -0.9, -0.2];
    }
    var _r = mp_keys(_right, _t), _l = mp_keys(_left, _t), _look = (_r[0] + _l[0]) * 0.5;
    _p.yaw = _look * 15;
    _p.roll = -_look * 5;
    _p.at = [_look * 0.18, 0.05 * sin(_t * 5), 0];
    _p.lean = -_look * 4;
    _p.gaze = [_look * 0.25, 0.10];
    _p.smile = 0.8;
    _p.open = 0.30 + 0.20 * sin(_t * 2.3);
    _p.brows = 0.35;
    _p.shut_left = mp_ramp(_t, 3.60, 3.66) * (1 - mp_ramp(_t, 3.72, 3.80)) + mp_ramp(_t, 8.9, 8.96) * (1 - mp_ramp(_t, 9.02, 9.1));
    _p.shut_right = _p.shut_left;
}
/// When the drawn player's fruits are where a finger passes: [second, hand (0 right, 1 left), fruit]
function mp_fruit_plan()
{
    return [[0.20, 0, 0], [0.74, 1, 1], [0.90, 0, 2], [1.42, 1, 4], [1.97, 0, 3], [2.36, 1, 5], [2.95, 0, 1], [3.06, 1, 0], [3.76, 0, 2], [4.12, 1, 3], [4.76, 0, 4], [4.88, 1, 1],
        [6.12, 0, 0], [6.13, 1, 0], [7.03, 0, 5], [7.16, 1, 1], [7.73, 0, 3], [8.13, 1, 2], [8.54, 0, 1], [9.06, 1, 4], [9.33, 0, 0], [9.94, 1, 5], [10.28, 0, 2]];
}

function MpPageFruit() : MpShowPage(MediaPipeTask.HandLandmarker, "hand_landmarker.task", __mp_hand_options(), mp_act_fruit, 12) constructor
{
    feed.view.aim = [0, -0.75, 0];
    feed.view.zoom = 2.45;
    feed.view.place = 0;
    hint = "Your index fingers are blades. Cut the fruit.";
    blades = [{ seen: 0, px: 0, py: 0, way: [], quick: 0 }, { seen: 0, px: 0, py: 0, way: [], quick: 0 }];
    found = [undefined, undefined];
    pieces = [];
    marks = [];         // the light of a cut
    drops = [];
    plan = [];
    last = -1;
    wait = 0;
    score = 0;
    juice = [[1.0, 0.10, 0.10], [1.0, 0.50, 0.05], [0.55, 0.85, 0.10], [1.0, 0.85, 0.15], [1.0, 0.30, 0.60], [0.95, 0.25, 0.20]];
    sizes = [0.150, 0.098, 0.082, 0.082, 0.112, 0.078];
    longs = [1.12, 1.0, 1.18, 1.25, 1.15, 1.05];

    // where the drawn player's finger will be: there the fruit has to be at that moment
    var _list = mp_fruit_plan();
    for (var _i = 0; _i < array_length(_list); _i++)
    {
        var _p = mp_player();
        mp_act_fruit(_p, _list[_i][0]);
        var _s = mp_player_solve(_p), _hand = _list[_i][1] == 0 ? _s.right_points : _s.left_points, _q = _hand[8], _v = feed.view;
        var _z = mp3_unit(mp3_sub(_v.aim, _v.eye)), _y = mp3_cross([1, 0, 0], _z), _d = mp3_sub(_q, _v.eye), _far = mp3_dot(_d, _z);
        array_push(plan, { at: _list[_i][0], hand: _list[_i][1], kind: _list[_i][2], px: 8 / 9 + _d[0] / _far * _v.zoom / 2, py: 0.5 - mp3_dot(_d, _y) / _far * _v.zoom / 2 });
    }

    static on_result = function(_info)
    {
        found = [undefined, undefined];
        for (var _i = 0; _i < _info.item_count; _i++)
        {
            var _h = mp_hand_found(self, _info, _i), _n = (_h.side == "Right") != _info.mirrored ? 0 : 1;
            if (found[_n] != undefined) _n = 1 - _n;
            found[_n] = _h;
        }
    };
    static grow = function(_kind, _px, _py, _vx, _vy, _hand = -1)
    {
        var _a = random(360), _b = random(360);
        array_push(pieces, { kind: _kind, px: _px, py: _py, vx: _vx, vy: _vy, size: sizes[_kind], half: false, hand: _hand, age: 0,
            up: mp3_unit([dcos(_a), dsin(_a), dcos(_b)]), side: [0, 0, 0], axis: mp3_unit([random_range(-1, 1), random_range(-1, 1), random_range(-0.4, 0.4)]), spin: random_range(100, 210) * choose(-1, 1) });
        var _f = pieces[array_length(pieces) - 1];
        _f.side = mp3_unit(mp3_cross(_f.up, [0.31, 0.53, 0.79]));
    };
    static turned = function(_v, _axis, _angle)
    {
        var _c = dcos(_angle), _s = dsin(_angle), _x = mp3_cross(_axis, _v), _d = mp3_dot(_axis, _v) * (1 - _c);
        return [_v[0] * _c + _x[0] * _s + _axis[0] * _d, _v[1] * _c + _x[1] * _s + _axis[1] * _d, _v[2] * _c + _x[2] * _s + _axis[2] * _d];
    };
    static cut = function(_f, _dx, _dy)
    {
        // along the way of the finger (y up): the cut's plane holds that way and looks a little at the viewer
        var _l = max(point_distance(0, 0, _dx, _dy), 0.0001), _nx = _dy / _l, _ny = _dx / _l, _c = juice[_f.kind];
        for (var _i = 0; _i < 2; _i++)
        {
            var _s = _i == 0 ? 1 : -1, _up = mp3_unit([_s * _nx, _s * _ny, _i == 0 ? 0.75 : 0.45]), _side = mp3_unit(mp3_cross(_up, [0.2, 0.3, 0.9]));
            // each half flies off to its own outer side
            var _o = -_s, _a = mp3_unit(mp3_cross(_up, [0, 0, 1]));
            array_push(pieces, { kind: _f.kind, px: _f.px + _o * _nx * _f.size * 0.12, py: _f.py - _o * _ny * _f.size * 0.12, vx: _f.vx * 0.5 + _o * _nx * 0.46 + _dx * 0.04, vy: _f.vy * 0.4 - _o * _ny * 0.30 - 0.22, size: _f.size, half: true, hand: -1, age: 0, up: _up, side: _side, axis: mp3_unit([_a[0], _a[1], random_range(-0.5, 0.5)]), spin: random_range(70, 130) * (_i == 0 ? -1 : 1) });
        }
        array_push(marks, { px: _f.px, py: _f.py, ang: point_direction(0, 0, _dx, _dy), life: 0.30, size: _f.size });
        repeat (46)
        {
            var _a = random(360), _v = random(1) * random_range(0.3, 1.5), _q = random_range(0.75, 1.0);
            array_push(drops, { px: _f.px + lengthdir_x(_f.size * 0.3, _a), py: _f.py + lengthdir_y(_f.size * 0.3, _a), vx: lengthdir_x(_v, _a) + _dx * 0.10, vy: lengthdir_y(_v, _a) * 0.8 - 0.25 + _dy * 0.08, size: random_range(0.003, 0.0125) * (1.15 - _v * 0.35), life: random_range(0.5, 1.3), colour: make_colour_rgb(255 * _c[0] * _q, 255 * _c[1] * _q, 255 * _c[2] * _q) });
        }
        score++;
    };
    static simulate = function(_dt)
    {
        var _g = 1.9;
        for (var _i = 0; _i < 2; _i++)
        {
            var _b = blades[_i], _f = found[_i];
            _b.seen -= _dt;
            for (var _k = array_length(_b.way) - 1; _k >= 0; _k--) { _b.way[_k].life -= _dt; if (_b.way[_k].life <= 0) array_delete(_b.way, _k, 1); }
            if (_f == undefined) continue;
            var _x = _f.points[8][0], _y = _f.points[8][1], _dx = 0, _dy = 0;
            if (_b.seen > 0) { _dx = (_x - _b.px) / _dt; _dy = (_y - _b.py) / _dt; }
            _b.quick = point_distance(0, 0, _dx, _dy);
            // cut what lies on the way from the last place to this one
            if (_b.quick > 0.35) for (var _n = array_length(pieces) - 1; _n >= 0; _n--)
            {
                var _p = pieces[_n];
                if (_p.half || _p.age < 0.15) continue;
                var _k2 = clamp(((_p.px - _b.px) * (_x - _b.px) + (_p.py - _b.py) * (_y - _b.py)) / max(sqr(_x - _b.px) + sqr(_y - _b.py), 0.000001), 0, 1);
                if (point_distance(_p.px, _p.py, lerp(_b.px, _x, _k2), lerp(_b.py, _y, _k2)) < _p.size * 0.55) { array_delete(pieces, _n, 1); cut(_p, _dx, _dy); }
            }
            _b.px = _x;
            _b.py = _y;
            _b.seen = 0.15;
            array_push(_b.way, { px: _x, py: _y, life: 0.22, wide: clamp(_b.quick / 2.2, 0.12, 1) });
        }
        // new fruit
        if (feed.camera > 0)
        {
            wait -= _dt;
            if (wait <= 0) { wait = random_range(0.5, 1.1); grow(irandom(5), random_range(0.3, 1.48), 1.15, random_range(-0.15, 0.15), -random_range(1.35, 1.75)); }
        }
        else
        {
            var _t = feed.time mod feed.length, _fly = 0.80, _n = array_length(plan);
            for (var _i = 0; _i < _n; _i++)
            {
                var _q = plan[_i], _left = _q.at - _t;
                if (_left < -feed.length / 2) _left += feed.length;
                var _was = last < 0 ? 99 : _left + _dt;
                if (_left > 0 && _left <= _fly && _was > _fly)
                {
                    // thrown so that it is just before its highest point when the finger comes
                    var _way = _q.hand == 0 ? 0.12 : -0.12, _vy = (_q.py - 1.15 - 0.5 * _g * sqr(_fly)) / _fly, _gone = _fly - _left;
                    grow(_q.kind, _q.px - _way * _left, 1.15 + _vy * _gone + 0.5 * _g * sqr(_gone), _way, _vy + _g * _gone, _q.hand);
                    pieces[array_length(pieces) - 1].age = _gone + 0.15;
                }
            }
            last = _t;
        }
        for (var _i = array_length(pieces) - 1; _i >= 0; _i--)
        {
            var _p = pieces[_i];
            _p.age += _dt;
            _p.px += _p.vx * _dt;
            _p.py += _p.vy * _dt + 0.5 * _g * sqr(_dt);
            _p.vy += _g * _dt;
            _p.up = mp3_unit(turned(_p.up, _p.axis, _p.spin * _dt));
            _p.side = mp3_unit(turned(_p.side, _p.axis, _p.spin * _dt));
            if (_p.py > 1.4 && _p.vy > 0) array_delete(pieces, _i, 1);
        }
        for (var _i = array_length(drops) - 1; _i >= 0; _i--)
        {
            var _d = drops[_i], _k = exp(-_dt * 1.7);
            _d.vx *= _k;
            _d.vy = _d.vy * _k + 1.7 * _dt;
            _d.px += _d.vx * _dt;
            _d.py += _d.vy * _dt;
            _d.life -= _dt;
            if (_d.life <= 0) { drops[_i] = drops[array_length(drops) - 1]; array_pop(drops); }
        }
        for (var _i = array_length(marks) - 1; _i >= 0; _i--) { marks[_i].life -= _dt; if (marks[_i].life <= 0) array_delete(marks, _i, 1); }
    };
    static compose = function(_w, _h)
    {
        draw_surface_stretched_ext(picture, 0, 0, _w, _h, make_colour_rgb(205, 200, 212), 1);     // a little darker, for the light of the blades
        ribbons(_w, _h);
        var _sh = shd_mp_fruit, _set = function(_name, _a, _b, _c, _d) { shader_set_uniform_f(shader_get_uniform(shd_mp_fruit, _name), _a, _b, _c, _d); };
        shader_set(_sh);
        for (var _i = 0; _i < array_length(pieces); _i++)
        {
            var _p = pieces[_i], _n = mp3_cross(_p.up, _p.side), _r = _p.size * 1.6 * _h, _x = _p.px * _h, _y = _p.py * _h;
            _set("u_kind", _p.kind, _p.half ? 1 : 0, longs[_p.kind], clock);
            _set("u_side", _p.side[0], _p.side[1], _p.side[2], 0);
            _set("u_up", _p.up[0], _p.up[1], _p.up[2], 0);
            _set("u_near", _n[0], _n[1], _n[2], 0);
            draw_primitive_begin_texture(pr_trianglestrip, -1);
            draw_vertex_texture(_x - _r, _y - _r, 0, 0);
            draw_vertex_texture(_x + _r, _y - _r, 1, 0);
            draw_vertex_texture(_x - _r, _y + _r, 0, 1);
            draw_vertex_texture(_x + _r, _y + _r, 1, 1);
            draw_primitive_end();
        }
        shader_reset();
        // juice: drops, long where they are quick
        for (var _i = 0; _i < array_length(drops); _i++)
        {
            var _d = drops[_i], _s = _d.size * _h * min(1, _d.life * 3), _q = 0.020, _x = _d.px * _h, _y = _d.py * _h, _a = point_direction(0, 0, _d.vx, _d.vy), _l = max(_s, point_distance(0, 0, _d.vx, _d.vy) * _q * _h);
            draw_primitive_begin(pr_trianglefan);
            draw_vertex_colour(_x, _y, merge_colour(_d.colour, c_white, 0.25), 0.95);
            for (var _k = 0; _k <= 12; _k++)
            {
                var _u = lengthdir_x(_l, _k * 30), _v = lengthdir_y(_s, _k * 30), _e = _k > 3 && _k < 9 ? 1 : 0.8;
                draw_vertex_colour(_x + lengthdir_x(_u * _e, _a) + lengthdir_x(_v, _a - 90), _y + lengthdir_y(_u * _e, _a) + lengthdir_y(_v, _a - 90), _d.colour, 0.80);
            }
            draw_primitive_end();
        }
    };
    /// The way of each finger: a ribbon that gets thinner to its end, and a white one inside it
    static ribbons = function(_w, _h)
    {
        for (var _i = 0; _i < 2; _i++)
        {
            var _b = blades[_i], _n = array_length(_b.way), _c = _i == 0 ? make_colour_rgb(0, 190, 255) : make_colour_rgb(255, 50, 190);
            if (_n > 2) for (var _k = 0; _k < 3; _k++)
            {
                draw_primitive_begin(pr_trianglestrip);
                for (var _j = 0; _j < _n; _j++)
                {
                    var _a = _b.way[max(_j - 1, 0)], _z = _b.way[min(_j + 1, _n - 1)], _q = _b.way[_j], _d = point_direction(_a.px, _a.py, _z.px, _z.py) + 90, _e = _j / (_n - 1), _r = _h * [0.030, 0.018, 0.008][_k] * _e * _q.wide;
                    draw_vertex_colour(_q.px * _h + lengthdir_x(_r, _d), _q.py * _h + lengthdir_y(_r, _d), _k == 2 ? c_white : _c, _e * [0.35, 0.9, 1][_k]);
                    draw_vertex_colour(_q.px * _h - lengthdir_x(_r, _d), _q.py * _h - lengthdir_y(_r, _d), _k == 2 ? c_white : _c, _e * [0.35, 0.9, 1][_k]);
                }
                draw_primitive_end();
            }
        }
    };
    static lights = function(_w, _h)
    {
        for (var _i = 0; _i < array_length(marks); _i++)
        {
            var _m = marks[_i], _k = _m.life / 0.30, _l = _m.size * (1.5 + 1.4 * (1 - _k)) * _h, _x = _m.px * _h, _y = _m.py * _h;
            draw_set_alpha(_k);
            mp_line(_x - lengthdir_x(_l, _m.ang), _y - lengthdir_y(_l, _m.ang), _x + lengthdir_x(_l, _m.ang), _y + lengthdir_y(_l, _m.ang), _h * 0.016 * _k, make_colour_rgb(255, 250, 225));
        }
        draw_set_alpha(1);
        for (var _i = 0; _i < 2; _i++)
        {
            var _b = blades[_i], _c = _i == 0 ? make_colour_rgb(70, 220, 255) : make_colour_rgb(255, 110, 220);
            if (_b.seen > 0) { mp_dot(_b.px * _h, _b.py * _h, _h * 0.050, _c); mp_dot(_b.px * _h, _b.py * _h, _h * 0.020, c_white); }
        }
    };
    static autotest_ready = function() { return score >= 2; };
}
