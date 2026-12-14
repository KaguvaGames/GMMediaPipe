// GMMediaPipe demo: made-up players. They give the landmarks and blendshapes MediaPipe would give for a person who does
// what we say, so the trackers can be tested, and the small games shown, without a camera. Only the landmarks the
// trackers read are filled in; the others stay at 0 with visibility 0.

#macro MP_SYNTH_ASPECT (4 / 3)

/// About -1..1, most often near 0, always the same series
function mp_noise()
{
    static _seed = 12345;
    var _sum = 0;
    for (var _i = 0; _i < 3; _i++)
    {
        _seed = (_seed * 16807) mod 2147483647;
        _sum += _seed / 2147483647;
    }
    return _sum / 1.5 - 1;
}

/// A calm face that looks ahead. Angles in degrees as mediapipe_head_angles gives them
function MpFace() constructor
{
    yaw = 0;
    pitch = 0;
    roll = 0;
    look_h = 0;         // where the eyes look: to the player's left, up
    look_v = 0;
    blink_l = 0.08;     // the model's blendshapes
    blink_r = 0.08;
    smile = 0.01;
    jaw = 0.01;
    brows = 0.04;
    pucker = 0.05;
    at_x = 0.5;         // place between the eyes, 0..1
    at_y = 0.4;
    size = 1;
    noise = 0.0006;     // how much landmarks tremble, in picture heights

    static __put = function(_p, _n, _x, _y, _z)
    {
        // pitch, yaw, roll; x to the right of the picture, y down, z away from the camera, in cm from between the eyes
        var _y1 = _y * dcos(pitch) + _z * dsin(pitch), _z1 = _z * dcos(pitch) - _y * dsin(pitch);
        var _x2 = _x * dcos(yaw) - _z1 * dsin(yaw), _z2 = _x * dsin(yaw) + _z1 * dcos(yaw);
        __place(_p, _n, _x2 * dcos(roll) - _y1 * dsin(roll), _x2 * dsin(roll) + _y1 * dcos(roll), _z2);
    }

    static __place = function(_p, _n, _x, _y, _z)
    {
        var _i = _n * MEDIAPIPE_LANDMARK_SIZE, _s = 0.022 * size;
        _p[@ _i] = at_x + (_x * _s + noise * mp_noise()) / MP_SYNTH_ASPECT;
        _p[@ _i + 1] = at_y + _y * _s + noise * mp_noise();
        _p[@ _i + 2] = (_z * _s + noise * mp_noise()) / MP_SYNTH_ASPECT;
        _p[@ _i + 3] = 1;
        _p[@ _i + 4] = 1;
    }

    static landmarks = function()
    {
        var _p = array_create(478 * MEDIAPIPE_LANDMARK_SIZE, 0);
        __put(_p, 10, 0, -6.5, 0);
        __put(_p, 2, 0, 4.2, 0);
        __put(_p, 33, -4.5, 0, 0.8);
        __put(_p, 133, -1.7, 0.1, 0.1);
        __put(_p, 362, 1.7, 0.1, 0.1);
        __put(_p, 263, 4.5, 0, 0.8);
        // the lids: the model's blink number goes with the height of the opening
        __put(_p, 159, -3.1, -0.45 * (1 - blink_r), 0);
        __put(_p, 145, -3.1, 0.45 * (1 - blink_r), 0);
        __put(_p, 386, 3.1, -0.45 * (1 - blink_l), 0);
        __put(_p, 374, 3.1, 0.45 * (1 - blink_l), 0);
        // the iris sits on an eyeball that turns by itself
        for (var _e = 0; _e < 2; _e++)
        {
            __put(_p, 468 + _e * 5, _e == 0 ? -3.1 : 3.1, 0, 1.2);
            var _i = (468 + _e * 5) * MEDIAPIPE_LANDMARK_SIZE, _s = 0.022 * size * 1.2;
            _p[_i] += dsin(look_h) * dcos(look_v) * _s / MP_SYNTH_ASPECT;
            _p[_i + 1] -= dsin(look_v) * _s;
        }
        return _p;
    }

    static shapes = function()
    {
        var _b = array_create(52, 0);
        _b[3] = brows;
        _b[4] = brows;
        _b[5] = brows;
        _b[9] = blink_l;
        _b[10] = blink_r;
        _b[25] = jaw;
        _b[38] = pucker;
        _b[44] = smile;
        _b[45] = smile;
        for (var _i = 1; _i < 52; _i++) _b[_i] = clamp(_b[_i] + 0.015 * mp_noise(), 0, 1);
        return _b;
    }

    /// Looks at a place (0..1) of a 34 x 19 cm laptop screen from 55 cm, the camera over its upper edge. The head does a
    /// third of the turn, the eyes the rest. (The player's left is the left of the screen.)
    static look_at_screen = function(_sx, _sy)
    {
        look_h = darctan2((0.5 - _sx) * 34, 55);
        look_v = -darctan2(_sy * 19 + 1, 55);
        yaw = look_h * 0.33;
        pitch = look_v * 0.33;
    }
}

/// A body that stands in front of the camera. Lengths in trunks (shoulders to hips)
function MpBody() constructor
{
    lift_l = 0;         // knees
    lift_r = 0;
    rise = 0;           // off the ground
    drop = 0;           // into the knees
    bend = 0;           // forward: the shoulders come down, the hips hardly
    sway = 0;           // sideways
    size = 1;
    show_knees = 1;
    noise = 0.002;

    static __place = function(_p, _n, _x, _y, _seen = 1)
    {
        var _i = _n * MEDIAPIPE_LANDMARK_SIZE, _t = 0.24 * size;
        _p[@ _i] = 0.5 + ((_x + sway) * _t + noise * mp_noise()) / MP_SYNTH_ASPECT;
        _p[@ _i + 1] = 0.55 + (_y - rise) * _t + noise * mp_noise();
        _p[@ _i + 3] = _seen;
        _p[@ _i + 4] = _seen;
    }

    static landmarks = function()
    {
        var _p = array_create(33 * MEDIAPIPE_LANDMARK_SIZE, 0);
        var _sh = -1 + drop + bend, _hip = drop + bend * 0.08, _knee = 0.82 + drop * 0.35;
        __place(_p, 0, 0, _sh - 0.5);
        __place(_p, 11, 0.36, _sh);
        __place(_p, 12, -0.36, _sh);
        __place(_p, 13, 0.5, _sh + 0.55);
        __place(_p, 14, -0.5, _sh + 0.55);
        __place(_p, 15, 0.45 - 0.2 * lift_r, _sh + 1 - lift_r);
        __place(_p, 16, -0.45 + 0.2 * lift_l, _sh + 1 - lift_l);
        __place(_p, 23, 0.2, _hip);
        __place(_p, 24, -0.2, _hip);
        __place(_p, 25, 0.24 + 0.2 * drop, _knee - lift_l, show_knees);
        __place(_p, 26, -0.24 - 0.2 * drop, _knee - lift_r, show_knees);
        __place(_p, 27, 0.22, 1.6 - 1.1 * lift_l, show_knees);
        __place(_p, 28, -0.22, 1.6 - 1.1 * lift_r, show_knees);
        return _p;
    }

    /// Marching: t in seconds, that many steps per second
    static march = function(_t, _per_second)
    {
        var _w = dsin(_t * _per_second * 180);
        lift_l = 0.32 * max(0, _w);
        lift_r = 0.32 * max(0, -_w);
        rise = 0.03 * abs(_w);
    }
}
