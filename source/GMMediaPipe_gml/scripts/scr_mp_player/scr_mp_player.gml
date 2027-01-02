// The drawn player: a cartoon character who stands in front of the pretend camera of the demo's pages. Here she gets her pose: where the
// joints of the body and of every finger are. The shader shd_mp_player works out her picture, and MediaPipe looks at that picture like at a
// camera's: it is told nothing. Lengths: her head is about 2 high. x to the right of the picture, y up, z towards the camera.

function mp3_add(_a, _b, _k = 1) { return [_a[0] + _b[0] * _k, _a[1] + _b[1] * _k, _a[2] + _b[2] * _k]; }
function mp3_sub(_a, _b) { return [_a[0] - _b[0], _a[1] - _b[1], _a[2] - _b[2]]; }
function mp3_dot(_a, _b) { return _a[0] * _b[0] + _a[1] * _b[1] + _a[2] * _b[2]; }
function mp3_cross(_a, _b) { return [_a[1] * _b[2] - _a[2] * _b[1], _a[2] * _b[0] - _a[0] * _b[2], _a[0] * _b[1] - _a[1] * _b[0]]; }
function mp3_length(_a) { return sqrt(mp3_dot(_a, _a)); }
function mp3_unit(_a) { var _l = max(0.00001, mp3_length(_a)); return [_a[0] / _l, _a[1] / _l, _a[2] / _l]; }
function mp3_mix(_a, _b, _k) { return [_a[0] + (_b[0] - _a[0]) * _k, _a[1] + (_b[1] - _a[1]) * _k, _a[2] + (_b[2] - _a[2]) * _k]; }
/// _v turned around the unit vector _n
function mp3_turn(_v, _n, _degrees)
{
    var _c = dcos(_degrees), _s = dsin(_degrees), _k = mp3_dot(_v, _n) * (1 - _c), _x = mp3_cross(_n, _v);
    return [_v[0] * _c + _x[0] * _s + _n[0] * _k, _v[1] * _c + _x[1] * _s + _n[1] * _k, _v[2] * _c + _x[2] * _s + _n[2] * _k];
}
function mp_soft(_k) { _k = clamp(_k, 0, 1); return _k * _k * (3 - 2 * _k); }
/// 0 before _from, 1 after _to, softly between
function mp_ramp(_t, _from, _to) { return mp_soft((_t - _from) / (_to - _from)); }

/// Key pictures: [[second, [numbers...]], ...]. The numbers at that second, on a smooth curve through the keys
function mp_keys(_keys, _t)
{
    var _n = array_length(_keys), _i = 0;
    while (_i < _n - 2 && _keys[_i + 1][0] <= _t) _i++;
    var _a = _keys[max(_i - 1, 0)], _b = _keys[_i], _c = _keys[min(_i + 1, _n - 1)], _d = _keys[min(_i + 2, _n - 1)];
    var _span = max(_c[0] - _b[0], 0.0001), _k = clamp((_t - _b[0]) / _span, 0, 1), _out = [];
    var _k2 = _k * _k, _k3 = _k2 * _k, _m = array_length(_b[1]);
    for (var _j = 0; _j < _m; _j++)
    {
        var _vb = _b[1][_j], _vc = _c[1][_j];
        var _tb = (_vc - _a[1][_j]) / max(_c[0] - _a[0], 0.0001) * _span, _tc = (_d[1][_j] - _vb) / max(_d[0] - _b[0], 0.0001) * _span;
        array_push(_out, (2 * _k3 - 3 * _k2 + 1) * _vb + (_k3 - 2 * _k2 + _k) * _tb + (3 * _k2 - 2 * _k3) * _vc + (_k3 - _k2) * _tc);
    }
    return _out;
}

// -------------------------------------------------------------------------------------------------------------------- the hand
/// How far the fingers are bent: thumb (across, bent), index, middle, ring, little finger (0 straight, 1 closed), spread (0..1)
function mp_hand_shape(_name)
{
    if (_name == "open") return [0, 0.02, 0.03, 0.02, 0.04, 0.08, 1];
    if (_name == "fist") return [1, 0.75, 1, 1, 1, 1, 0];
    if (_name == "point") return [0.95, 0.7, 0.02, 1, 1, 1, 0.1];
    if (_name == "two") return [0.95, 0.75, 0.02, 0.02, 1, 1, 1];
    if (_name == "thumb") return [-0.45, -0.1, 1, 1, 1, 1, 0];
    if (_name == "cup") return [0.15, 0.25, 0.30, 0.28, 0.32, 0.36, 0.6];
    return [0.15, 0.15, 0.12, 0.16, 0.22, 0.28, 0.35];      // at rest
}

/// The 21 points of a hand, as MediaPipe numbers them, each [x, y, z, thickness]; then the ways the five nails look, and the palm.
/// _side: 1 = her right hand (left in the picture), -1 = her left. _up: from the wrist to the fingers, _palm: where the palm looks
function mp_hand_points(_wrist, _up, _palm, _side, _shape, _size)
{
    _up = mp3_unit(_up);
    _palm = mp3_unit(mp3_add(_palm, _up, -mp3_dot(_palm, _up)));
    var _x = mp3_cross(_up, _palm);             // towards the thumb of a right hand
    if (_side < 0) _x = mp3_add([0, 0, 0], _x, -1);
    var _out = [[_wrist[0], _wrist[1], _wrist[2], 0.190 * _size]], _nails = [];
    var _knuckle = [[0.27, 0.90, 0.00], [0.055, 0.95, 0.03], [-0.155, 0.89, 0.01], [-0.335, 0.77, -0.04]];
    var _bone = [[0.46, 0.28, 0.20], [0.51, 0.32, 0.21], [0.47, 0.30, 0.21], [0.37, 0.22, 0.18]];
    var _thick = [0.118, 0.120, 0.113, 0.098], _fan = [13, 3, -7, -18];
    // the thumb
    var _across = _shape[0], _bent = _shape[1];
    var _p = mp3_add(mp3_add(mp3_add(_wrist, _x, 0.20 * _size), _up, 0.20 * _size), _palm, 0.07 * _size);
    array_push(_out, [_p[0], _p[1], _p[2], 0.170 * _size]);
    var _dir = mp3_unit(mp3_add(mp3_add(mp3_add([0, 0, 0], _x, 0.72 - 0.25 * _across), _up, 0.70 - 0.05 * _across), _palm, 0.22 + 0.50 * max(_across, 0)));
    var _axis = mp3_unit(mp3_add(mp3_add([0, 0, 0], _up, 0.75), _x, -0.35)); // it folds over the palm around this
    var _len = [0.42, 0.34, 0.27], _wide = [0.140, 0.122, 0.098], _turn = [38 * _across, 42 * _bent + 20 * max(_across, 0), 55 * _bent];
    for (var _i = 0; _i < 3; _i++)
    {
        _dir = mp3_turn(_dir, _axis, (_i == 0 ? 0.3 : 1) * _turn[_i] * -_side);
        if (_i == 0) _dir = mp3_unit(mp3_add(_dir, _up, -0.25 * min(_across, 0) * 2));
        _p = mp3_add(_p, _dir, _len[_i] * _size);
        array_push(_out, [_p[0], _p[1], _p[2], _wide[_i] * _size]);
    }
    array_push(_nails, mp3_unit(mp3_add(mp3_add(_x, _palm, -0.35 + 0.2 * _across), _dir, -mp3_dot(mp3_add(_x, _palm, -0.35 + 0.2 * _across), _dir))));
    // the four fingers
    for (var _f = 0; _f < 4; _f++)
    {
        var _k = _knuckle[_f], _c = _shape[2 + _f], _a = _fan[_f] * (0.25 + 0.75 * _shape[6]) * (1 - 0.75 * _c) * _side;
        _p = mp3_add(mp3_add(mp3_add(_wrist, _x, _k[0] * _size), _up, _k[1] * _size), _palm, _k[2] * _size);
        array_push(_out, [_p[0], _p[1], _p[2], (_thick[_f] + 0.014) * _size]);
        var _dn = mp3_turn(_up, _palm, -_a), _hinge = mp3_turn(mp3_cross(_up, _palm), _palm, -_a), _back = mp3_add([0, 0, 0], _palm, -1);
        var _deg = [82 * _c, 100 * _c, 62 * _c];
        for (var _i = 0; _i < 3; _i++)
        {
            _dn = mp3_turn(_dn, _hinge, _deg[_i]);
            _back = mp3_turn(_back, _hinge, _deg[_i]);
            _p = mp3_add(_p, _dn, _bone[_f][_i] * _size);
            array_push(_out, [_p[0], _p[1], _p[2], (_thick[_f] - 0.012 * _i) * _size]);
        }
        array_push(_nails, _back);
    }
    return { points: _out, nails: _nails, palm: _palm };
}

// -------------------------------------------------------------------------------------------------------------------- the body
/// The elbow (or knee) between two points, for two bones of these lengths. _pole: the side where it goes
function mp_bend(_a, _b, _l1, _l2, _pole)
{
    var _d = mp3_sub(_b, _a), _l = clamp(mp3_length(_d), 0.05, (_l1 + _l2) * 0.999), _n = mp3_unit(_d);
    var _along = (_l1 * _l1 - _l2 * _l2 + _l * _l) / (2 * _l), _off = sqrt(max(_l1 * _l1 - _along * _along, 0));
    var _q = mp3_unit(mp3_add(_pole, _n, -mp3_dot(_pole, _n)));
    return mp3_add(mp3_add(_a, _n, _along), _q, _off);
}

/// Everything that a pose is made of. Change what you need, then mp_player_solve()
function mp_player()
{
    return {
        open: 0, smile: 0.35, kiss: 0, brows: 0, shut_left: 0, shut_right: 0, yaw: 0, pitch: 0, roll: 0,    // the face, as in MpDragonFace
        gaze: [0, 0],
        at: [0, 0, 0], lean: 0, twist: 0,           // where the chest is moved to, and how the trunk leans (degrees)
        // her right hand (left in the picture) and her left: the wrist, where the fingers and the palm point to, the shape, where the elbow goes
        right: { wrist: [-1.7, -3.6, 0.6], up: [0, -1, 0.1], palm: [1, 0, 0], shape: mp_hand_shape("rest"), pole: [-0.5, -0.6, -0.6] },
        left: { wrist: [1.7, -3.6, 0.6], up: [0, -1, 0.1], palm: [-1, 0, 0], shape: mp_hand_shape("rest"), pole: [0.5, -0.6, -0.6] },
        hips: [0, -4.9, -0.1], foot_right: [-0.75, -9.9, 0], foot_left: [0.75, -9.9, 0], knees: 0.35,
        hand_size: 0.86
    };
}

/// Works out the numbers for the shader: u_body (16 points) and u_hand (42 points), u_more (12 directions)
function mp_player_solve(_p)
{
    var _tip = function(_v, _p) { var _q = mp3_turn(mp3_turn([_v[0], _v[1] + 4.9, _v[2]], [0, 1, 0], _p.twist), [0, 0, 1], _p.lean); return [_q[0] + _p.at[0], _q[1] - 4.9 + _p.at[1], _q[2] + _p.at[2]]; };
    var _neck = _tip([0, -1.35, -0.12], _p), _sr = _tip([-1.12, -1.92, -0.15], _p), _sl = _tip([1.12, -1.92, -0.15], _p), _chest = _tip([0, -2.6, -0.12], _p);
    var _hr = mp3_add(_p.hips, [-0.48, 0, 0]), _hl = mp3_add(_p.hips, [0.48, 0, 0]);
    var _wr = _p.right.wrist, _wl = _p.left.wrist;
    // an arm is never longer than it is
    var _reach = 3.85, _d = mp3_sub(_wr, _sr), _l = mp3_length(_d);
    if (_l > _reach) _wr = mp3_add(_sr, _d, _reach / _l);
    _d = mp3_sub(_wl, _sl);
    _l = mp3_length(_d);
    if (_l > _reach) _wl = mp3_add(_sl, _d, _reach / _l);
    var _er = mp_bend(_sr, _wr, 1.95, 1.95, _p.right.pole), _el = mp_bend(_sl, _wl, 1.95, 1.95, _p.left.pole);
    var _kr = mp_bend(_hr, _p.foot_right, 2.5, 2.5, [-_p.knees, 0, 1]), _kl = mp_bend(_hl, _p.foot_left, 2.5, 2.5, [_p.knees, 0, 1]);
    var _head = _tip([0, 0, 0], _p);
    var _body = [_head, _neck, _chest, _p.hips, _sr, _er, _wr, _sl, _el, _wl, _hr, _kr, _p.foot_right, _hl, _kl, _p.foot_left];
    var _a = mp_hand_points(_wr, _p.right.up, _p.right.palm, 1, _p.right.shape, _p.hand_size);
    var _b = mp_hand_points(_wl, _p.left.up, _p.left.palm, -1, _p.left.shape, _p.hand_size);
    var _flat = [[], [], []], _lists = [_body, _a.points, _b.points, _a.nails, [_a.palm], _b.nails, [_b.palm]], _where = [0, 1, 1, 2, 2, 2, 2];
    for (var _i = 0; _i < 7; _i++) for (var _j = 0; _j < array_length(_lists[_i]); _j++)
    {
        var _v = _lists[_i][_j];
        array_push(_flat[_where[_i]], _v[0], _v[1], _v[2], array_length(_v) > 3 ? _v[3] : 0);
    }
    return { body: _flat[0], hands: _flat[1], ways: _flat[2], right_points: _a.points, left_points: _b.points };
}
