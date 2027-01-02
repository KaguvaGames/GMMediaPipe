// The page "Magic hands": fire burns on one open palm, lightning on the other. A fist puts it out. Bring both hands together, and a ball grows
// between them; spread them again and it flies at you.

/// What the drawn player does (12 seconds, again and again)
function mp_act_fire(_p, _t)
{
    // x, y, z of the wrist; the palm's direction; for her right hand. The left does the same, mirrored, a little later
    static _way = [[0.0, [-1.62, -1.75, 2.3, 0.15, 0.1, 1]], [0.8, [-1.95, -1.35, 2.2, 0.0, 0.1, 1]], [1.6, [-1.55, -1.60, 2.6, 0.2, 0.1, 1]], [2.4, [-1.80, -1.45, 2.4, 0.15, 0.1, 1]],
        [3.3, [-0.72, -2.30, 2.8, 0.62, 0.25, 0.8]], [4.2, [-0.86, -2.20, 2.8, 0.62, 0.25, 0.8]], [5.0, [-0.90, -2.25, 2.4, 0.6, 0.25, 0.8]], [5.35, [-1.00, -2.00, 2.9, 0.45, 0.15, 1]], [5.65, [-1.95, -1.60, 3.9, 0.1, 0.05, 1]],
        [6.6, [-1.90, -1.65, 3.6, 0.1, 0.05, 1]], [7.5, [-1.70, -1.75, 2.5, 0.1, 0.0, 1]], [8.6, [-1.72, -1.80, 2.4, 0.1, 0.0, 1]], [9.4, [-1.66, -1.60, 2.6, 0.1, 0.1, 1]], [10.6, [-1.85, -1.45, 2.3, 0.1, 0.1, 1]], [12, [-1.62, -1.75, 2.3, 0.15, 0.1, 1]]];
    var _close = mp_ramp(_t, 7.4, 7.65) * (1 - mp_ramp(_t, 8.9, 9.1)), _together = mp_ramp(_t, 2.7, 3.3) * (1 - mp_ramp(_t, 5.2, 5.5)), _names = ["right", "left"];
    for (var _i = 0; _i < 2; _i++)
    {
        var _s = _i == 0 ? 1 : -1, _h = _i == 0 ? _p.right : _p.left, _late = _i == 0 ? 0 : 0.10;
        var _v = mp_keys(_way, max(_t - _late, 0)), _shake = _together * 0.025 * mp_ramp(_t, 3.4, 4.8);
        _h.wrist = [_s * _v[0] + _shake * sin(_t * 41 + _i), _v[1] + (_i == 0 ? 0 : 0.16 * sin(_t * 1.9) * (1 - _together)) + _shake * sin(_t * 53), _v[2]];
        _h.palm = [_s * _v[3], _v[4], _v[5]];
        _h.up = [-_s * (0.16 - 0.10 * _together) + 0.06 * sin(_t * 2.1 + _i), 1, -0.05 + 0.15 * _together];
        _h.pole = [-_s * 0.9, -0.8, -0.2];
        var _open = mp_hand_shape("open"), _fist = mp_hand_shape("fist"), _shape = [];
        for (var _k = 0; _k < 7; _k++)
        {
            var _wave = _k > 1 && _k < 6 ? 0.07 + 0.07 * sin(_t * 3.4 + _k * 0.9 + _i * 2) : 0;
            array_push(_shape, lerp(_open[_k] + _wave + _together * (_k > 1 && _k < 6 ? 0.12 : 0), _fist[_k], _close));
        }
        _h.shape = _shape;
    }
    _p.yaw = 9 * sin(_t * 0.9) * (1 - _together);
    _p.roll = 4 * sin(_t * 1.3);
    _p.pitch = 7 * _together - 4 * mp_ramp(_t, 5.4, 5.7) * (1 - mp_ramp(_t, 6.4, 7));
    _p.gaze = [0.28 * sin(_t * 0.9) * (1 - _together), -0.20 * _together];
    _p.smile = 0.75 - 0.3 * _together;
    _p.open = 0.55 * mp_ramp(_t, 5.35, 5.6) * (1 - mp_ramp(_t, 6.3, 6.8)) + 0.12 * (1 - _together);
    _p.brows = 0.35 + 0.4 * mp_ramp(_t, 5.3, 5.6) * (1 - mp_ramp(_t, 6.5, 7));
    _p.shut_left = mp_ramp(_t, 1.9, 1.97) * (1 - mp_ramp(_t, 2.03, 2.12)) + mp_ramp(_t, 7.0, 7.07) * (1 - mp_ramp(_t, 7.13, 7.22));
    _p.shut_right = _p.shut_left;
    _p.at = [0.10 * sin(_t * 0.9), 0.04 * sin(_t * 1.8), 0.25 * mp_ramp(_t, 5.3, 5.6) * (1 - mp_ramp(_t, 6.6, 7.3))];
    _p.lean = 2 * sin(_t * 0.9);
}

function MpPageFire() : MpShowPage(MediaPipeTask.GestureRecognizer, "gesture_recognizer.task", __mp_hand_options(), mp_act_fire, 12) constructor
{
    feed.view.place = 1;
    feed.view.bright = 1.25;
    hint = "Open hands make fire and lightning, a fist puts them out. Hands together: a ball. Apart again: it flies.";
    // the right hand has the fire, the left one the lightning
    hands = [{ px: 0, py: 0, size: 0.1, power: 0, seen: 0, open: 0, vx: 0, vy: 0, points: [] }, { px: 0, py: 0, size: 0.1, power: 0, seen: 0, open: 0, vx: 0, vy: 0, points: [] }];
    found = [undefined, undefined];
    ball = { px: 0, py: 0, size: 0, power: 0, fly: 0, turn: 0 };
    charge = 0;
    rest = 0;
    flash = 0;
    gap = 9;

    static on_result = function(_info)
    {
        found = [undefined, undefined];
        for (var _i = 0; _i < _info.item_count; _i++)
        {
            var _h = mp_hand_found(self, _info, _i), _n = _h.side == "Right" ? 0 : 1;
            if (_info.mirrored) _n = 1 - _n;
            if (found[_n] != undefined) _n = 1 - _n;
            found[_n] = _h;
        }
        // both hands: the one on the left of the picture is the right hand of somebody who looks at the camera
        if (_info.item_count == 2 && (found[0].mx > found[1].mx) != _info.mirrored) { var _a = found[0]; found[0] = found[1]; found[1] = _a; }
    };

    static simulate = function(_dt)
    {
        for (var _i = 0; _i < 2; _i++)
        {
            var _h = hands[_i], _f = found[_i];
            if (_f != undefined)
            {
                var _k = _h.seen <= 0 ? 1 : 1 - exp(-_dt * 30), _ox = _h.px, _oy = _h.py;
                _h.px = lerp(_h.px, _f.mx, _k);
                _h.py = lerp(_h.py, _f.my, _k);
                _h.size = lerp(_h.size, _f.size, _h.seen <= 0 ? 1 : 1 - exp(-_dt * 14));
                _h.open = lerp(_h.open, _f.open, 1 - exp(-_dt * 20));
                _h.points = _f.points;
                if (_h.seen > 0)
                {
                    _h.vx = lerp(_h.vx, (_h.px - _ox) / _dt, 1 - exp(-_dt * 10));
                    _h.vy = lerp(_h.vy, (_h.py - _oy) / _dt, 1 - exp(-_dt * 10));
                }
                _h.seen = 0.35;
            }
            else _h.seen -= _dt;
            var _was = _h.power, _on = _h.seen > 0 && _h.open > 0.45 && rest <= 0;
            _h.power = clamp(_h.power + (_on ? 3.2 : -4.5) * _dt, 0, 1);
            if (_was <= 0 && _h.power > 0 && clock > 0.1) repeat (26)
            {
                var _a = random(360), _v = random_range(0.2, 0.8);
                spark(_h.px, _h.py, lengthdir_x(_v, _a), lengthdir_y(_v, _a) - 0.2, random_range(0.3, 0.8), 0.006, _i == 0 ? make_colour_rgb(255, 150, 40) : make_colour_rgb(90, 170, 255));
            }
        }
        rest = max(rest - _dt, 0);
        var _a = hands[0], _b = hands[1], _both = _a.power > 0.5 && _b.power > 0.5, _mid = (_a.size + _b.size) / 2;
        gap = point_distance(_a.px, _a.py, _b.px, _b.py) / max(_mid, 0.01);
        if (ball.fly <= 0)
        {
            if (_both && gap < 3.1) charge = min(charge + _dt / 1.3, 1);
            else if (charge > 0.6 && gap > 3.5 && _a.seen > 0 && _b.seen > 0)
            {
                ball.fly = 0.001;
                flash = 0.22;
                repeat (70)
                {
                    var _d = random(360), _v = random_range(0.3, 1.9);
                    spark(ball.px, ball.py, lengthdir_x(_v, _d), lengthdir_y(_v, _d), random_range(0.4, 1.1), random_range(0.004, 0.010), choose(make_colour_rgb(255, 150, 40), make_colour_rgb(90, 170, 255), make_colour_rgb(255, 225, 190)), 0.5);
                }
            }
            else charge = max(charge - _dt * 1.5, 0);
            ball.px = lerp(ball.px, (_a.px + _b.px) / 2, charge < 0.1 ? 1 : 1 - exp(-_dt * 25));
            ball.py = lerp(ball.py, (_a.py + _b.py) / 2 - _mid * 0.25, charge < 0.1 ? 1 : 1 - exp(-_dt * 25));
            ball.size = _mid * (0.15 + 0.85 * mp_soft(charge)) * (1 + 0.03 * sin(clock * 40) * charge);
            ball.power = clamp(charge * 3, 0, 1);
        }
        else
        {
            ball.fly += _dt;
            ball.size *= exp(_dt * 5.2);
            ball.px = lerp(ball.px, 16 / 18, _dt * 2);
            ball.power = clamp(1.3 - ball.fly * 2.4, 0, 1);
            if (ball.fly > 0.42 && charge > 0) { flash = 0.62; charge = 0; rest = 0.9; }
            if (ball.fly > 0.7) ball.fly = 0;
        }
        ball.turn += _dt * (2 + 6 * charge);
        flash = max(flash - _dt * 1.7, 0);
        move_sparks(_dt);
        var _n = floor((clock + _dt) * 60) - floor(clock * 60);
        repeat (clamp(_n, 0, 3))
        {
            if (hands[0].power > 0.3 && charge < 0.8) spark(_a.px + random_range(-0.5, 0.5) * _a.size, _a.py - _a.size * random_range(0.2, 1.4), random_range(-0.08, 0.08) + _a.vx * 0.2, random_range(-0.5, -0.15), random_range(0.4, 1.0), random_range(0.002, 0.005), make_colour_rgb(255, 140, 40), -0.35);
            if (charge > 0.1 && ball.fly <= 0)
            {
                // drawn into the ball
                var _d = random(360), _r = ball.size * random_range(1.5, 2.8), _x = ball.px + lengthdir_x(_r, _d), _y = ball.py + lengthdir_y(_r, _d), _q = random_range(0.25, 0.45);
                spark(_x, _y, (ball.px - _x) / _q, (ball.py - _y) / _q, _q, 0.004, choose(make_colour_rgb(255, 150, 50), make_colour_rgb(100, 180, 255)), 0);
            }
        }
    };

    static lights = function(_w, _h)
    {
        draw_sparks(_h);
        var _b = hands[1], _tips = [4, 8, 12, 16, 20], _seed = floor(clock * 22), _blue = make_colour_rgb(110, 185, 255);
        if (_b.power > 0.05 && array_length(_b.points) == 21 && _b.seen > 0)
        {
            var _wide = _h * 0.0055 * _b.power;
            for (var _i = 0; _i < 5; _i++)
            {
                var _p = _b.points[_tips[_i]];
                draw_set_alpha(_b.power);
                mp_zap(_b.px * _h, _b.py * _h, _p[0] * _h, _p[1] * _h, _seed + _i * 7.7, 0.30, _wide, _blue);
                if (_i < 4)
                {
                    var _q = _b.points[_tips[_i + 1]];
                    if ((_seed + _i) mod 3 != 0) mp_zap(_p[0] * _h, _p[1] * _h, _q[0] * _h, _q[1] * _h, _seed + _i * 3.1, 0.5, _wide * 0.75, _blue);
                }
                mp_dot(_p[0] * _h, _p[1] * _h, _h * 0.030 * _b.power, _blue);
            }
            draw_set_alpha(1);
        }
        // lightning from the hands into the ball
        if (charge > 0.15 && ball.fly <= 0) for (var _k = 0; _k < 2; _k++) for (var _i = 0; _i < 3; _i++)
        {
            var _g = hands[_k];
            if (array_length(_g.points) < 21) continue;
            var _p = _g.points[_tips[1 + _i]];
            mp_zap(_p[0] * _h, _p[1] * _h, ball.px * _h, ball.py * _h, _seed + _i * 5.3 + _k * 31, 0.25, _h * 0.004, _k == 0 ? make_colour_rgb(255, 160, 70) : _blue);
        }
    };

    static compose = function(_w, _h)
    {
        var _sh = shd_mp_magic, _a = hands[0], _b = hands[1], _left = 1 - mp_soft(charge * 1.6);
        shader_set(_sh);
        mp_uniform(_sh, "u_view", _w / _h, clock, 0.55, flash);
        mp_uniform(_sh, "u_fire", _a.px, _a.py, _a.size * 1.05, _a.power * _left);
        mp_uniform(_sh, "u_bolt", _b.px, _b.py, _b.size * 0.95, _b.power * _left);
        mp_uniform(_sh, "u_ball", ball.px, ball.py, max(ball.size, 0.001), ball.power);
        mp_uniform(_sh, "u_wind", clamp(-_a.vx * 0.5, -0.6, 0.6), 0, ball.turn);
        gpu_set_blendenable(false);
        mp_cover(_w, _h, surface_get_texture(picture));
        gpu_set_blendenable(true);
        shader_reset();
    };
    static autotest_ready = function() { return hands[0].seen > 0 && hands[1].seen > 0 && clock > 6; };
}
