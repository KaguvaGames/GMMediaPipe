// GMMediaPipe_Tools: surfaces and sprites in, arrays and drawings out, on top of the extension's buffer functions.
// Part of the extension: copy it together with GMMediaPipe_API and GMMediaPipe_web.

// Landmark numbers of a hand (HandLandmarker, GestureRecognizer)
#macro MEDIAPIPE_HAND_WRIST 0
#macro MEDIAPIPE_HAND_THUMB_TIP 4
#macro MEDIAPIPE_HAND_INDEX_KNUCKLE 5
#macro MEDIAPIPE_HAND_INDEX_TIP 8
#macro MEDIAPIPE_HAND_MIDDLE_KNUCKLE 9
#macro MEDIAPIPE_HAND_MIDDLE_TIP 12
#macro MEDIAPIPE_HAND_RING_TIP 16
#macro MEDIAPIPE_HAND_PINKY_TIP 20
// Landmark numbers of a body (PoseLandmarker). Left and right are the person's own
#macro MEDIAPIPE_POSE_NOSE 0
#macro MEDIAPIPE_POSE_LEFT_SHOULDER 11
#macro MEDIAPIPE_POSE_RIGHT_SHOULDER 12
#macro MEDIAPIPE_POSE_LEFT_ELBOW 13
#macro MEDIAPIPE_POSE_RIGHT_ELBOW 14
#macro MEDIAPIPE_POSE_LEFT_WRIST 15
#macro MEDIAPIPE_POSE_RIGHT_WRIST 16
#macro MEDIAPIPE_POSE_LEFT_HIP 23
#macro MEDIAPIPE_POSE_RIGHT_HIP 24
#macro MEDIAPIPE_POSE_LEFT_KNEE 25
#macro MEDIAPIPE_POSE_RIGHT_KNEE 26
#macro MEDIAPIPE_POSE_LEFT_ANKLE 27
#macro MEDIAPIPE_POSE_RIGHT_ANKLE 28
// Landmark numbers of a face (FaceLandmarker)
#macro MEDIAPIPE_FACE_NOSE_TIP 1
#macro MEDIAPIPE_FACE_FOREHEAD 10
#macro MEDIAPIPE_FACE_CHIN 152
#macro MEDIAPIPE_FACE_RIGHT_EYE_OUTER 33
#macro MEDIAPIPE_FACE_LEFT_EYE_OUTER 263
#macro MEDIAPIPE_FACE_LIP_TOP 13
#macro MEDIAPIPE_FACE_LIP_BOTTOM 14

// Floats per landmark in MediaPipeData.Landmarks / WorldLandmarks: x, y, z, visibility, presence
#macro MEDIAPIPE_LANDMARK_SIZE 5

// Pictures with a side longer than this are drawn smaller before they are read back from the graphics card. The models
// look at 128 to 320 pixels, so a bigger picture only costs time (and finds smaller hands and faces in wide shots).
#macro MEDIAPIPE_INPUT_SIZE 640

// ---------------------------------------------------------------------------------------------------------------------
// Surfaces and sprites in
// ---------------------------------------------------------------------------------------------------------------------

/// The shared surface and buffer of the functions below
function __mediapipe_input()
{
    static _input = { surface: -1, buffer: -1, bytes: 0, width: 0, height: 0 };
    return _input;
}

/// Frees the surface and buffer kept by mediapipe_*_surface / _sprite (they come back when needed)
function mediapipe_tools_free()
{
    var _in = __mediapipe_input();
    if (surface_exists(_in.surface)) surface_free(_in.surface);
    if (_in.buffer != -1) buffer_delete(_in.buffer);
    _in.surface = -1;
    _in.buffer = -1;
    _in.bytes = 0;
}

function __mediapipe_input_begin(_w, _h, _max_size)
{
    var _in = __mediapipe_input();
    var _scale = min(1, _max_size / max(_w, _h));
    _in.width = max(1, round(_w * _scale));
    _in.height = max(1, round(_h * _scale));
    if (surface_exists(_in.surface) && (surface_get_width(_in.surface) != _in.width || surface_get_height(_in.surface) != _in.height))
    {
        surface_free(_in.surface);
        _in.surface = -1;
    }
    if (!surface_exists(_in.surface)) _in.surface = surface_create(_in.width, _in.height);
    surface_set_target(_in.surface);
    draw_clear_alpha(c_black, 1);
    gpu_push_state();
    gpu_set_blendenable(false);
    gpu_set_tex_filter(true);
    return _scale;
}

function __mediapipe_input_end()
{
    gpu_pop_state();
    surface_reset_target();
    __mediapipe_read_surface(__mediapipe_input().surface);
}

function __mediapipe_read_surface(_surface)
{
    var _in = __mediapipe_input();
    _in.width = surface_get_width(_surface);
    _in.height = surface_get_height(_surface);
    var _bytes = _in.width * _in.height * 4;
    if (_in.buffer == -1 || _in.bytes < _bytes)
    {
        if (_in.buffer != -1) buffer_delete(_in.buffer);
        _in.buffer = buffer_create(_bytes, buffer_fixed, 1);
        _in.bytes = _bytes;
    }
    buffer_get_surface(_in.buffer, _surface, 0);
}

function __mediapipe_take_surface(_surface, _max_size)
{
    var _w = surface_get_width(_surface), _h = surface_get_height(_surface);
    if (max(_w, _h) <= _max_size)
    {
        __mediapipe_read_surface(_surface);
        return;
    }
    var _scale = __mediapipe_input_begin(_w, _h, _max_size);
    draw_surface_ext(_surface, 0, 0, _scale, _scale, 0, c_white, 1);
    __mediapipe_input_end();
}

/// mediapipe_detect_surface(task, surface, [rotation], [max_size]): Image mode. Returns a result handle or a negative
/// MediaPipeStatus. Call it outside surface_set_target of the same surface.
function mediapipe_detect_surface(_task, _surface, _rotation = 0, _max_size = MEDIAPIPE_INPUT_SIZE)
{
    if (!surface_exists(_surface)) return MediaPipeStatus.InvalidArgument;
    __mediapipe_take_surface(_surface, _max_size);
    var _in = __mediapipe_input();
    return mediapipe_detect_buffer(_task, _in.buffer, 0, _in.width, _in.height, 0, MediaPipeFormat.Rgba8, _rotation);
}

/// mediapipe_submit_surface(task, surface, [timestamp], [rotation], [max_size]): Live mode. Reading a surface back
/// makes the graphics card wait, so it does nothing (and returns NotReady) while the task still has a frame to do.
function mediapipe_submit_surface(_task, _surface, _timestamp = current_time, _rotation = 0, _max_size = MEDIAPIPE_INPUT_SIZE)
{
    if (!surface_exists(_surface)) return MediaPipeStatus.InvalidArgument;
    if (!mediapipe_task_is_ready(_task) || mediapipe_task_get_stats(_task).working) return MediaPipeStatus.NotReady;
    __mediapipe_take_surface(_surface, _max_size);
    var _in = __mediapipe_input();
    return mediapipe_submit_buffer(_task, _in.buffer, 0, _in.width, _in.height, 0, MediaPipeFormat.Rgba8, _rotation, _timestamp);
}

/// mediapipe_detect_sprite(task, sprite, [subimg], [max_size]): Image mode. Returns a result handle or a negative
/// MediaPipeStatus
function mediapipe_detect_sprite(_task, _sprite, _subimg = 0, _max_size = MEDIAPIPE_INPUT_SIZE)
{
    if (!sprite_exists(_sprite)) return MediaPipeStatus.InvalidArgument;
    var _scale = __mediapipe_input_begin(sprite_get_width(_sprite), sprite_get_height(_sprite), _max_size);
    draw_sprite_ext(_sprite, _subimg, sprite_get_xoffset(_sprite) * _scale, sprite_get_yoffset(_sprite) * _scale, _scale, _scale, 0, c_white, 1);
    __mediapipe_input_end();
    var _in = __mediapipe_input();
    return mediapipe_detect_buffer(_task, _in.buffer, 0, _in.width, _in.height, 0, MediaPipeFormat.Rgba8, 0);
}

// ---------------------------------------------------------------------------------------------------------------------
// Results out
// ---------------------------------------------------------------------------------------------------------------------

function __mediapipe_float_buffer()
{
    static _buffer = buffer_create(478 * MEDIAPIPE_LANDMARK_SIZE * 4, buffer_fixed, 1);
    return _buffer;
}

/// mediapipe_result_array(result, data, [item]): the numbers of one hand / body / face / object (MediaPipeData) as an
/// array of reals. Landmark n starts at n * MEDIAPIPE_LANDMARK_SIZE. An empty array when there are none.
function mediapipe_result_array(_result, _data, _item = 0)
{
    var _buffer = __mediapipe_float_buffer();
    var _n = mediapipe_result_read(_result, _data, _item, _buffer, 0);
    if (_n <= 0) return [];
    var _out = array_create(_n, 0);
    for (var _i = 0; _i < _n; _i++) _out[_i] = buffer_peek(_buffer, _i * 4, buffer_f32);
    return _out;
}

/// mediapipe_result_mask_surface(result, [mask], [surface]): the mask as a surface, white with the mask as alpha.
/// Pass the surface it returned last time to use it again; you free it. mask: -1 = the category mask (alpha = class
/// number). Returns -1 when the result has no such mask.
function mediapipe_result_mask_surface(_result, _mask = 0, _surface = -1)
{
    var _info = mediapipe_result_get_info(_result);
    var _w = _info.mask_width, _h = _info.mask_height;
    if (!_info.success || _w <= 0) return -1;
    var _buffer = buffer_create(_w * _h * 4, buffer_fixed, 1);
    if (mediapipe_result_read_mask(_result, _mask, MediaPipeMaskFormat.Rgba8, _buffer, 0) < 0)
    {
        buffer_delete(_buffer);
        return -1;
    }
    if (surface_exists(_surface) && (surface_get_width(_surface) != _w || surface_get_height(_surface) != _h))
    {
        surface_free(_surface);
        _surface = -1;
    }
    if (!surface_exists(_surface)) _surface = surface_create(_w, _h);
    buffer_set_used_size(_buffer, _w * _h * 4);
    buffer_set_surface(_buffer, _surface, 0);
    buffer_delete(_buffer);
    return _surface;
}

/// mediapipe_orient(points, rotation, mirrored, [stride]): turns x, y (0..1) of an array from mediapipe_result_array so
/// they fit a picture shown upright (rotation, mirrored: from the result's info). Changes the array and returns it.
/// Only needed when the frames came with a rotation, as a phone camera's do.
function mediapipe_orient(_points, _rotation, _mirrored, _stride = MEDIAPIPE_LANDMARK_SIZE)
{
    if (_rotation == 0 && !_mirrored) return _points;
    for (var _i = 0; _i + 1 < array_length(_points); _i += _stride)
    {
        var _x = _points[_i], _y = _points[_i + 1], _nx = _x, _ny = _y;
        switch (_rotation)
        {
            case 90: _nx = 1 - _y; _ny = _x; break;
            case 180: _nx = 1 - _x; _ny = 1 - _y; break;
            case 270: _nx = _y; _ny = 1 - _x; break;
        }
        _points[_i] = _mirrored ? 1 - _nx : _nx;
        _points[_i + 1] = _ny;
    }
    return _points;
}

// ---------------------------------------------------------------------------------------------------------------------
// Skeletons
// ---------------------------------------------------------------------------------------------------------------------

/// Pairs of landmark numbers to join with lines: [a, b, a, b, ...]
function mediapipe_hand_lines()
{
    static _lines = [0, 1, 1, 2, 2, 3, 3, 4, 0, 5, 5, 6, 6, 7, 7, 8, 5, 9, 9, 10, 10, 11, 11, 12, 9, 13, 13, 14, 14, 15, 15, 16,
                     13, 17, 0, 17, 17, 18, 18, 19, 19, 20];
    return _lines;
}

function mediapipe_pose_lines()
{
    static _lines = [0, 1, 1, 2, 2, 3, 3, 7, 0, 4, 4, 5, 5, 6, 6, 8, 9, 10, 11, 12, 11, 13, 13, 15, 15, 17, 15, 19, 15, 21, 17, 19,
                     12, 14, 14, 16, 16, 18, 16, 20, 16, 22, 18, 20, 11, 23, 12, 24, 23, 24, 23, 25, 24, 26, 25, 27, 26, 28,
                     27, 29, 28, 30, 29, 31, 30, 32, 27, 31, 28, 32];
    return _lines;
}

/// The outline of the face, both eyes, both eyebrows and the lips
function mediapipe_face_lines()
{
    static _lines = undefined;
    if (_lines != undefined) return _lines;
    var _loops = [
        [10, 338, 297, 332, 284, 251, 389, 356, 454, 323, 361, 288, 397, 365, 379, 378, 400, 377, 152, 148, 176, 149, 150, 136,
         172, 58, 132, 93, 234, 127, 162, 21, 54, 103, 67, 109, 10],
        [33, 7, 163, 144, 145, 153, 154, 155, 133, 173, 157, 158, 159, 160, 161, 246, 33],
        [263, 249, 390, 373, 374, 380, 381, 382, 362, 398, 384, 385, 386, 387, 388, 466, 263],
        [46, 53, 52, 65, 55], [70, 63, 105, 66, 107], [276, 283, 282, 295, 285], [300, 293, 334, 296, 336],
        [61, 146, 91, 181, 84, 17, 314, 405, 321, 375, 291, 409, 270, 269, 267, 0, 37, 39, 40, 185, 61],
        [78, 95, 88, 178, 87, 14, 317, 402, 318, 324, 308, 415, 310, 311, 312, 13, 82, 81, 80, 191, 78],
    ];
    _lines = [];
    for (var _i = 0; _i < array_length(_loops); _i++)
    {
        var _loop = _loops[_i];
        for (var _k = 0; _k + 1 < array_length(_loop); _k++) array_push(_lines, _loop[_k], _loop[_k + 1]);
    }
    return _lines;
}

/// mediapipe_draw_landmarks(points, lines, x, y, width, height, [colour], [radius]): draws a skeleton over a picture
/// drawn at x, y with that size. points: from mediapipe_result_array; lines: mediapipe_hand_lines()... or []. Landmarks
/// that MediaPipe thinks can't be seen (visibility under 0.3) are left out.
function mediapipe_draw_landmarks(_points, _lines, _x, _y, _w, _h, _colour = c_lime, _radius = 4)
{
    var _size = MEDIAPIPE_LANDMARK_SIZE;
    var _count = array_length(_points) div _size;
    draw_set_colour(_colour);
    for (var _i = 0; _i + 1 < array_length(_lines); _i += 2)
    {
        var _a = _lines[_i] * _size, _b = _lines[_i + 1] * _size;
        if (_a >= array_length(_points) || _b >= array_length(_points)) continue;
        if (_points[_a + 3] < 0.3 || _points[_b + 3] < 0.3) continue;
        draw_line_width(_x + _points[_a] * _w, _y + _points[_a + 1] * _h, _x + _points[_b] * _w, _y + _points[_b + 1] * _h, max(1, _radius * 0.7));
    }
    draw_set_colour(c_white);
    if (_radius > 0)
    {
        for (var _k = 0; _k < _count; _k++)
        {
            if (_points[_k * _size + 3] < 0.3) continue;
            draw_circle(_x + _points[_k * _size] * _w, _y + _points[_k * _size + 1] * _h, _radius, false);
        }
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Steady pointer
// ---------------------------------------------------------------------------------------------------------------------

/// new MediaPipeSmoother([min_cutoff], [beta]): steadies a point that comes from landmarks (the "1 euro" filter). It is
/// slow when the point is nearly still, so a cursor doesn't shake, and quick when it moves.
/// min_cutoff (Hz): lower = steadier. beta: higher = less delay in fast moves. Positions in 0..1.
function MediaPipeSmoother(_min_cutoff = 1.2, _beta = 12) constructor
{
    min_cutoff = _min_cutoff;
    beta = _beta;
    x = 0;
    y = 0;
    __dx = 0;
    __dy = 0;
    __time = -1;

    static __alpha = function(_cutoff, _dt)
    {
        var _tau = 1 / (2 * pi * _cutoff);
        return 1 / (1 + _tau / _dt);
    }

    /// Adds a position measured at _time (ms); read x and y afterwards
    static add = function(_px, _py, _time = current_time)
    {
        if (__time < 0 || _time - __time > 500)
        {
            x = _px;
            y = _py;
            __dx = 0;
            __dy = 0;
        }
        else if (_time > __time)
        {
            var _dt = (_time - __time) / 1000;
            var _ad = __alpha(1, _dt);
            __dx += _ad * ((_px - x) / _dt - __dx);
            __dy += _ad * ((_py - y) / _dt - __dy);
            var _a = __alpha(min_cutoff + beta * point_distance(0, 0, __dx, __dy), _dt);
            x += _a * (_px - x);
            y += _a * (_py - y);
        }
        __time = _time;
    }

    /// Forgets the past: the next position is taken as it is
    static reset = function()
    {
        __time = -1;
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Face actions, gaze and walking on the spot: what the three trackers below share
// ---------------------------------------------------------------------------------------------------------------------

/// What MediaPipeFaceActions recognises. Left and right are the player's own
enum MediaPipeFaceAction
{
    Smile = 0,
    MouthOpen = 1,
    BlinkLeft = 2,      // one eye only: a wink
    BlinkRight = 3,
    EyesClosed = 4,     // both eyes, longer than a natural blink
    BrowsUp = 5,
    Kiss = 6,
    TiltLeft = 7,       // the head leans to the player's left shoulder
    TiltRight = 8,
    Nod = 9,            // "yes": down, up, down. Pressed for a moment
    Shake = 10,         // "no": side, side, side. Pressed for a moment
    Count = 11
}

/// What MediaPipeWalker recognises
enum MediaPipeBodyAction
{
    Step = 0,           // pressed for a moment at every step
    Jump = 1,
    Crouch = 2,
    Count = 3
}

/// A button moved by results, which arrive at their own pace, and read by the game once per step: a press and its
/// release between two game steps are both seen
function __MediaPipeButton() constructor
{
    is_on = false;
    was_pressed = false;
    was_released = false;
    is_held = false;
    __downs = 0;
    __ups = 0;

    /// Returns true when it changed
    static put = function(_on)
    {
        if (_on == is_on) return false;
        is_on = _on;
        if (_on) __downs++;
        else __ups++;
        return true;
    }

    static advance = function()
    {
        was_pressed = __downs > 0;
        was_released = __ups > 0;
        is_held = is_on || was_pressed;
        __downs = 0;
        __ups = 0;
    }
}

/// The middle value of an array (0 when it is empty). part: 0.5 = the median, 0.8 = only a fifth is higher
function __mediapipe_median(_values, _part = 0.5)
{
    var _n = array_length(_values);
    if (_n == 0) return 0;
    var _copy = array_create(_n, 0);
    array_copy(_copy, 0, _values, 0, _n);
    array_sort(_copy, true);
    var _at = (_n - 1) * _part, _low = floor(_at);
    return lerp(_copy[_low], _copy[min(_low + 1, _n - 1)], _at - _low);
}

/// Landmarks of an item with the picture upright and not mirrored, and that picture's width / height
function __mediapipe_upright(_info, _item)
{
    var _turned = _info.rotation == 90 || _info.rotation == 270;
    var _w = max(1, _info.image_width), _h = max(1, _info.image_height);
    return {
        points: mediapipe_orient(mediapipe_result_array(_info.result, MediaPipeData.Landmarks, _item), _info.rotation, false),
        aspect: _turned ? _h / _w : _w / _h
    };
}

// The line from the forehead to the nose is not parallel to the face: this makes a head that looks ahead about 0
#macro MEDIAPIPE_HEAD_PITCH_OFFSET (-8)

/// mediapipe_head_angles(points, aspect): [yaw, pitch, roll] in degrees, from the landmarks of an upright face that is
/// not mirrored. aspect: the picture's width / height. yaw > 0: turned to the player's left. pitch > 0: looking up.
/// roll > 0: leaning to the player's left shoulder. The lips and the chin are not used, so talking doesn't move them.
function mediapipe_head_angles(_p, _aspect)
{
    var _a = MEDIAPIPE_FACE_RIGHT_EYE_OUTER * MEDIAPIPE_LANDMARK_SIZE, _b = MEDIAPIPE_FACE_LEFT_EYE_OUTER * MEDIAPIPE_LANDMARK_SIZE;
    var _c = MEDIAPIPE_FACE_FOREHEAD * MEDIAPIPE_LANDMARK_SIZE, _d = 2 * MEDIAPIPE_LANDMARK_SIZE;   // 2: under the nose
    if (array_length(_p) <= _b + 2) return [0, 0, 0];
    var _ax = (_p[_b] - _p[_a]) * _aspect, _ay = _p[_b + 1] - _p[_a + 1], _az = (_p[_b + 2] - _p[_a + 2]) * _aspect;
    var _dx = (_p[_d] - _p[_c]) * _aspect, _dy = _p[_d + 1] - _p[_c + 1], _dz = (_p[_d + 2] - _p[_c + 2]) * _aspect;
    // out of the face, to the camera: -(across x down)
    var _nx = -(_ay * _dz - _az * _dy), _ny = -(_az * _dx - _ax * _dz), _nz = -(_ax * _dy - _ay * _dx);
    var _len = sqrt(_nx * _nx + _ny * _ny + _nz * _nz);
    if (_len < 0.0000001) return [0, 0, 0];
    return [darctan2(_nx, -_nz), darcsin(clamp(-_ny / _len, -1, 1)) + MEDIAPIPE_HEAD_PITCH_OFFSET, darctan2(_ay, _ax)];
}

// ---------------------------------------------------------------------------------------------------------------------
// Face actions
// ---------------------------------------------------------------------------------------------------------------------

/// Counts swings of an angle: "count" moves of at least "degrees", each the other way, within "window" ms. The other
/// axis has to move clearly less, so looking around diagonally is neither a nod nor a shake.
function __MediaPipeSwings(_degrees, _count, _window) constructor
{
    degrees = _degrees;
    count = _count;
    window = _window;
    __side = 0;
    __low = 0;
    __high = 0;
    __times = [];
    __past = [];
    __rest_until = -infinity;

    static forget = function()
    {
        __side = 0;
        __times = [];
        __past = [];
    }

    static add = function(_v, _other, _time)
    {
        while (array_length(__past) > 0 && _time - __past[0].t > window) array_delete(__past, 0, 1);
        while (array_length(__times) > 0 && _time - __times[0] > window) array_delete(__times, 0, 1);
        array_push(__past, { t: _time, v: _v, o: _other });
        var _n = array_length(__times);
        // a head that came to rest starts again from where it is
        if (array_length(__past) == 1 || (__side != 0 && (_n == 0 || _time - __times[_n - 1] > 600)))
        {
            __side = 0;
            __low = _v;
            __high = _v;
            return false;
        }
        var _turned = false;
        __low = min(__low, _v);
        __high = max(__high, _v);
        if (__side <= 0 && _v - __low >= degrees)
        {
            __side = 1;
            __high = _v;
            _turned = true;
        }
        else if (__side >= 0 && __high - _v >= degrees)
        {
            __side = -1;
            __low = _v;
            _turned = true;
        }
        if (!_turned) return false;
        array_push(__times, _time);
        if (array_length(__times) < count || _time < __rest_until) return false;
        var _v0 = infinity, _v1 = -infinity, _o0 = infinity, _o1 = -infinity;
        for (var _i = 0; _i < array_length(__past); _i++)
        {
            var _q = __past[_i];
            _v0 = min(_v0, _q.v);
            _v1 = max(_v1, _q.v);
            _o0 = min(_o0, _q.o);
            _o1 = max(_o1, _q.o);
        }
        if (_o1 - _o0 > 0.7 * (_v1 - _v0)) return false;
        __times = [];
        __rest_until = _time + 700;
        return true;
    }
}

/// new MediaPipeFaceActions([on_event]): turns a face into buttons. Needs a FaceLandmarker task made with
/// options.blendshapes = true.
///   listener:  face.update(_info);
///   Step:      face.step();  if (face.pressed(MediaPipeFaceAction.Smile)) ...
/// calibrate() while the player looks ahead with a calm face makes it fit that player; it works roughly without it.
/// on_event(action, down) is called at once, from update().
function MediaPipeFaceActions(_on_event = undefined) constructor
{
    on_event = _on_event;
    tracking = false;           // a face is seen
    calibrated = false;
    calibrating = false;
    calibration_ok = true;      // false: the last calibrate_action() saw too little
    swap_sides = false;         // true when you give the task pictures that are already mirrored
    yaw = 0;                    // degrees from the calibrated position: see mediapipe_head_angles
    pitch = 0;
    roll = 0;
    // Per action. neutral, peak: the model's value (tilt: degrees) at rest and done fully. press_at, release_at: parts of
    // the way between them. hold_ms: how long it has to last before it counts.
    settings = [
        { neutral: 0.02, peak: 0.75, press_at: 0.55, release_at: 0.35, hold_ms: 100 },  // Smile
        { neutral: 0.02, peak: 0.60, press_at: 0.55, release_at: 0.30, hold_ms: 60 },   // MouthOpen
        { neutral: 0.10, peak: 0.65, press_at: 0.60, release_at: 0.35, hold_ms: 130 },  // BlinkLeft
        { neutral: 0.10, peak: 0.65, press_at: 0.60, release_at: 0.35, hold_ms: 130 },  // BlinkRight
        { neutral: 0.00, peak: 1.00, press_at: 0.60, release_at: 0.35, hold_ms: 400 },  // EyesClosed (from the two above)
        { neutral: 0.05, peak: 0.70, press_at: 0.55, release_at: 0.30, hold_ms: 100 },  // BrowsUp
        { neutral: 0.10, peak: 0.95, press_at: 0.60, release_at: 0.35, hold_ms: 200 },  // Kiss
        { neutral: 0.00, peak: 16.0, press_at: 1.00, release_at: 0.60, hold_ms: 80 },   // TiltLeft
        { neutral: 0.00, peak: 16.0, press_at: 1.00, release_at: 0.60, hold_ms: 80 },   // TiltRight
    ];
    nods = new __MediaPipeSwings(6, 3, 1400);
    shakes = new __MediaPipeSwings(9, 3, 1400);

    __buttons = [];
    __amounts = array_create(MediaPipeFaceAction.Count, 0);
    __since = array_create(MediaPipeFaceAction.Count, -1);
    __until = array_create(MediaPipeFaceAction.Count, 0);
    for (var _i = 0; _i < MediaPipeFaceAction.Count; _i++) array_push(__buttons, new __MediaPipeButton());
    __zero = [0, 0, 0];
    __time = -1;
    __arrived = 0;
    __samples = [];
    __cal_ms = 0;
    __cal_from = -1;
    __cal_action = -1;

    /// Starts learning the calm face: the player looks ahead and relaxes for that long
    static calibrate = function(_ms = 1200)
    {
        calibrating = true;
        __cal_action = -1;
        __cal_ms = _ms;
        __cal_from = -1;
        __samples = [];
    }

    /// Optional, after calibrate(): the player does one action (Smile to TiltRight, not EyesClosed) as far as is
    /// comfortable, and that becomes its full strength. Read calibration_ok when calibrating is false again.
    static calibrate_action = function(_action, _ms = 1200)
    {
        if (_action < 0 || _action > MediaPipeFaceAction.TiltRight || _action == MediaPipeFaceAction.EyesClosed) return false;
        calibrate(_ms);
        __cal_action = _action;
        return true;
    }

    /// 0 to 1 (a bit more is possible): how strongly an action is done now. Always 0 for Nod and Shake
    static amount = function(_action) { return __amounts[_action]; }
    static pressed = function(_action) { return __buttons[_action].was_pressed; }
    static held = function(_action) { return __buttons[_action].is_held; }
    static released = function(_action) { return __buttons[_action].was_released; }

    /// Once per game step, before pressed() / held() / released()
    static step = function()
    {
        if (tracking && current_time - __arrived > 700) __lose();
        for (var _i = 0; _i < MediaPipeFaceAction.Count; _i++) __buttons[_i].advance();
    }

    /// From the task's listener, with every result
    static update = function(_info, _item = 0)
    {
        if (!_info.success) return;
        if (_info.item_count <= _item)
        {
            add_nothing(_info.timestamp);
            return;
        }
        var _u = __mediapipe_upright(_info, _item);
        add(mediapipe_result_array(_info.result, MediaPipeData.Blendshapes, _item), _u.points, _u.aspect, _info.timestamp);
    }

    /// A result without a face
    static add_nothing = function(_time)
    {
        if (tracking && _time - __time > 300) __lose();
    }

    /// The same as update() with numbers from elsewhere: 52 blendshapes, landmarks, width / height, time in ms
    static add = function(_shapes, _points, _aspect, _time)
    {
        if (array_length(_shapes) < 52 || _time <= __time) return;
        if (!tracking || _time - __time > 500)
        {
            nods.forget();
            shakes.forget();
        }
        tracking = true;
        __time = _time;
        __arrived = current_time;
        var _angles = mediapipe_head_angles(_points, _aspect);
        if (swap_sides)
        {
            _angles[0] = -_angles[0];
            _angles[2] = -_angles[2];
        }
        var _l = swap_sides ? 10 : 9, _r = swap_sides ? 9 : 10;
        // the model's own numbers (MediaPipeCategoryKind.Blendshape gives their names)
        var _raw = [
            (_shapes[44] + _shapes[45]) / 2,                    // mouthSmileLeft, mouthSmileRight
            _shapes[25],                                        // jawOpen
            _shapes[_l], _shapes[_r],                           // eyeBlinkLeft, eyeBlinkRight
            0,
            max(_shapes[3], (_shapes[4] + _shapes[5]) / 2),     // browInnerUp, browOuterUpLeft, browOuterUpRight
            _shapes[38],                                        // mouthPucker
            _angles[2] - __zero[2], __zero[2] - _angles[2]
        ];
        if (calibrating)
        {
            __calibrate_add(_raw, _angles, _time);
            return;
        }
        yaw = _angles[0] - __zero[0];
        pitch = _angles[1] - __zero[1];
        roll = _angles[2] - __zero[2];
        for (var _i = 0; _i < array_length(_raw); _i++)
        {
            var _s = settings[_i];
            __amounts[_i] = clamp((_raw[_i] - _s.neutral) / max(0.0001, _s.peak - _s.neutral), 0, 1.5);
        }
        var _bl = __amounts[MediaPipeFaceAction.BlinkLeft], _br = __amounts[MediaPipeFaceAction.BlinkRight];
        __amounts[MediaPipeFaceAction.EyesClosed] = min(_bl, _br);

        __judge(MediaPipeFaceAction.Smile, true, _time);
        __judge(MediaPipeFaceAction.MouthOpen, true, _time);
        __judge(MediaPipeFaceAction.BrowsUp, true, _time);
        __judge(MediaPipeFaceAction.Kiss, __amounts[MediaPipeFaceAction.MouthOpen] < 0.5, _time);
        // a head turned away or looking down hides the eyes: that is no blink
        var _clear = abs(yaw) < 25 && pitch > -14;
        var _apart_l = __buttons[MediaPipeFaceAction.BlinkLeft].is_on ? 0.15 : 0.35;
        var _apart_r = __buttons[MediaPipeFaceAction.BlinkRight].is_on ? 0.15 : 0.35;
        __judge(MediaPipeFaceAction.BlinkLeft, _clear && _bl - _br > _apart_l, _time);
        __judge(MediaPipeFaceAction.BlinkRight, _clear && _br - _bl > _apart_r, _time);
        __judge(MediaPipeFaceAction.EyesClosed, _clear, _time);
        __judge(MediaPipeFaceAction.TiltLeft, true, _time);
        __judge(MediaPipeFaceAction.TiltRight, true, _time);
        __moment(MediaPipeFaceAction.Nod, nods.add(pitch, yaw, _time), _time);
        __moment(MediaPipeFaceAction.Shake, shakes.add(yaw, pitch, _time), _time);
    }

    static __put = function(_action, _on)
    {
        if (__buttons[_action].put(_on) && on_event != undefined) on_event(_action, _on);
    }

    static __judge = function(_action, _allowed, _time)
    {
        var _s = settings[_action], _a = __amounts[_action];
        if (__buttons[_action].is_on)
        {
            if (!_allowed || _a < _s.release_at) __put(_action, false);
            __since[_action] = -1;
            return;
        }
        if (!_allowed || _a < _s.press_at)
        {
            __since[_action] = -1;
            return;
        }
        if (__since[_action] < 0) __since[_action] = _time;
        if (_time - __since[_action] >= _s.hold_ms) __put(_action, true);
    }

    static __moment = function(_action, _now, _time)
    {
        if (_now)
        {
            __until[_action] = _time + 250;
            __put(_action, true);
        }
        else if (_time >= __until[_action]) __put(_action, false);
    }

    static __lose = function()
    {
        tracking = false;
        nods.forget();
        shakes.forget();
        __release_all();
    }

    static __release_all = function()
    {
        for (var _i = 0; _i < MediaPipeFaceAction.Count; _i++)
        {
            __amounts[_i] = 0;
            __since[_i] = -1;
            __put(_i, false);
        }
    }

    static __calibrate_add = function(_raw, _angles, _time)
    {
        __release_all();
        if (__cal_from < 0) __cal_from = _time;
        array_push(__samples, { raw: _raw, angles: _angles });
        var _n = array_length(__samples);
        if (_time - __cal_from < __cal_ms || _n < 6) return;
        calibrating = false;
        calibration_ok = true;
        nods.forget();
        shakes.forget();
        var _column = array_create(_n, 0);
        if (__cal_action >= 0)
        {
            for (var _i = 0; _i < _n; _i++) _column[_i] = __samples[_i].raw[__cal_action];
            var _s = settings[__cal_action], _peak = __mediapipe_median(_column, 0.7);
            // too close to the calm face to tell them apart: keep the old value
            calibration_ok = _peak - _s.neutral >= (__cal_action >= MediaPipeFaceAction.TiltLeft ? 8 : 0.15);
            if (calibration_ok) _s.peak = _peak;
        }
        else
        {
            for (var _a = 0; _a < 3; _a++)
            {
                for (var _i = 0; _i < _n; _i++) _column[_i] = __samples[_i].angles[_a];
                __zero[_a] = __mediapipe_median(_column);
            }
            // a median: a blink while calibrating does no harm
            for (var _c = 0; _c <= MediaPipeFaceAction.Kiss; _c++)
            {
                if (_c == MediaPipeFaceAction.EyesClosed) continue;
                for (var _i = 0; _i < _n; _i++) _column[_i] = __samples[_i].raw[_c];
                var _t = settings[_c];
                _t.neutral = __mediapipe_median(_column);
                // a calm face that already scores high needs a bigger number, but never more than the model gives
                _t.peak = max(_t.neutral + 0.15, min(1, max(_t.peak, _t.neutral + 0.25)));
            }
            calibrated = true;
        }
        __samples = [];
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Where on the screen the player looks
// ---------------------------------------------------------------------------------------------------------------------

/// mediapipe_gaze_angles(points, aspect): [across, up, open] of an upright face that is not mirrored: the direction of
/// the eyes in degrees (head and eyes together; across > 0: to the player's left), and how open the eyes are (the
/// height of the opening / its width, about 0.3; closed: under 0.12). Good for changes, not as exact angles.
function mediapipe_gaze_angles(_p, _aspect)
{
    static _eyes = [[33, 133, 468, 159, 145], [362, 263, 473, 386, 374]];   // corners, iris, upper and lower lid
    if (array_length(_p) < 478 * MEDIAPIPE_LANDMARK_SIZE) return [0, 0, 0];
    var _side = 0, _down = 0, _open = 0, _sum = 0;
    for (var _e = 0; _e < 2; _e++)
    {
        var _n = _eyes[_e], _a = _n[0] * MEDIAPIPE_LANDMARK_SIZE, _b = _n[1] * MEDIAPIPE_LANDMARK_SIZE, _i = _n[2] * MEDIAPIPE_LANDMARK_SIZE;
        var _t = _n[3] * MEDIAPIPE_LANDMARK_SIZE, _u = _n[4] * MEDIAPIPE_LANDMARK_SIZE;
        var _ex = (_p[_b] - _p[_a]) * _aspect, _ey = _p[_b + 1] - _p[_a + 1];
        var _len = sqrt(_ex * _ex + _ey * _ey);
        if (_len < 0.000001) continue;
        // the iris from the middle between the corners, along and across the line that joins them
        var _ix = (_p[_i] - (_p[_a] + _p[_b]) / 2) * _aspect, _iy = _p[_i + 1] - (_p[_a + 1] + _p[_b + 1]) / 2;
        _side += (_ix * _ex + _iy * _ey) / _len;
        _down += (_iy * _ex - _ix * _ey) / _len;
        _open += point_distance(_p[_t] * _aspect, _p[_t + 1], _p[_u] * _aspect, _p[_u + 1]);
        _sum += _len;   // the eye that is nearer to the camera counts more
    }
    if (_sum <= 0) return [0, 0, 0];
    var _head = mediapipe_head_angles(_p, _aspect);
    // an eyeball of 12 mm radius between corners that are about 29 mm apart
    return [_head[0] + darcsin(clamp(2.4 * _side / _sum, -1, 1)), _head[1] - darcsin(clamp(2.4 * _down / _sum, -1, 1)), _open / _sum];
}

/// Solves a * x = b (a: rows of arrays; both are changed). Returns x, or undefined when there is no single answer
function __mediapipe_solve(_a, _b)
{
    var _n = array_length(_b);
    for (var _c = 0; _c < _n; _c++)
    {
        var _best = _c;
        for (var _r = _c + 1; _r < _n; _r++) if (abs(_a[_r][_c]) > abs(_a[_best][_c])) _best = _r;
        if (abs(_a[_best][_c]) < 0.000000001) return undefined;
        if (_best != _c)
        {
            var _row = _a[_c], _val = _b[_c];
            _a[_c] = _a[_best];
            _a[_best] = _row;
            _b[_c] = _b[_best];
            _b[_best] = _val;
        }
        for (var _r = _c + 1; _r < _n; _r++)
        {
            var _f = _a[_r][_c] / _a[_c][_c];
            for (var _k = _c; _k < _n; _k++) _a[_r][_k] -= _f * _a[_c][_k];
            _b[_r] -= _f * _b[_c];
        }
    }
    var _x = array_create(_n, 0);
    for (var _c = _n - 1; _c >= 0; _c--)
    {
        var _v = _b[_c];
        for (var _k = _c + 1; _k < _n; _k++) _v -= _a[_c][_k] * _x[_k];
        _x[_c] = _v / _a[_c][_c];
    }
    return _x;
}

/// new MediaPipeGaze(): where on the screen the player looks, from a FaceLandmarker task. COARSE: made for a few big
/// buttons, not for a mouse pointer. Calibrate first; it holds while the head stays about where it was.
///   listener:      gaze.update(_info);
///   calibration:   gaze.calibrate(9); then draw a dot at target_x, target_y (0..1) while gaze.calibrating
///                  (mediapipe_draw_gaze_calibration does it)
///   afterwards:    gaze.x, gaze.y (0..1 across the screen); gaze.error_x, error_y: how far off it is for this player
function MediaPipeGaze() constructor
{
    x = 0.5;
    y = 0.5;
    tracking = false;           // a face is seen
    blinking = false;           // x, y stay where they were
    calibrated = false;
    head_moved = false;         // the head is far from where it was: calibrate again
    calibrating = false;
    calibration_ok = false;     // false after calibrating: the eyes were not seen to follow the dots
    checking = false;           // the dots on new places at the end, only to measure the error
    target_x = 0.5;
    target_y = 0.5;
    target_progress = 0;        // 0..1 of this dot
    target_number = 0;
    target_count = 0;
    error_x = 1;                // mean distance, in screen widths / heights, at dots that were not used to learn
    error_y = 1;
    worst_x = 1;
    worst_y = 1;
    settle_ms = 800;            // the eyes travel to a new dot
    sample_ms = 800;
    smoother = new MediaPipeSmoother(0.5, 2);

    __targets = [];
    __learn = 0;
    __medians = [];
    __places = [];
    __across = [];
    __ups = [];
    __opens = [];
    __from = -1;
    __fit = undefined;
    __open = 0.3;
    __place = [0, 0, 1];
    __time = -1;

    /// Starts a calibration with 5 to 9 dots, then (check) 4 dots on other places that measure the error
    static calibrate = function(_count = 9, _check = true)
    {
        static _nine = [[0.5, 0.5], [0.08, 0.08], [0.92, 0.92], [0.92, 0.08], [0.08, 0.92], [0.5, 0.08], [0.5, 0.92], [0.08, 0.5], [0.92, 0.5]];
        static _extra = [[0.29, 0.29], [0.71, 0.71], [0.71, 0.29], [0.29, 0.71]];
        _count = clamp(_count, 5, 9);
        __targets = [];
        for (var _i = 0; _i < _count; _i++) array_push(__targets, _nine[_i]);
        __learn = _count;
        if (_check) for (var _i = 0; _i < 4; _i++) array_push(__targets, _extra[_i]);
        __medians = [];
        __places = [];
        calibrating = true;
        calibrated = false;
        calibration_ok = false;
        head_moved = false;
        target_count = array_length(__targets);
        target_number = 0;
        __next_target();
    }

    static cancel = function()
    {
        calibrating = false;
        checking = false;
    }

    static __next_target = function()
    {
        target_x = __targets[target_number][0];
        target_y = __targets[target_number][1];
        target_progress = 0;
        checking = target_number >= __learn;
        __from = -1;
    }

    /// From the task's listener, with every result
    static update = function(_info, _item = 0)
    {
        if (!_info.success) return;
        if (_info.item_count <= _item)
        {
            if (_info.timestamp - __time > 300) tracking = false;
            return;
        }
        var _u = __mediapipe_upright(_info, _item);
        add(_u.points, _u.aspect, _info.timestamp);
    }

    /// The same as update() with numbers from elsewhere: landmarks, width / height, time in ms
    static add = function(_p, _aspect, _time)
    {
        if (array_length(_p) < 478 * MEDIAPIPE_LANDMARK_SIZE || _time <= __time) return;
        tracking = true;
        var _pause = _time - __time;
        __time = _time;
        var _g = mediapipe_gaze_angles(_p, _aspect);
        var _a = MEDIAPIPE_FACE_RIGHT_EYE_OUTER * MEDIAPIPE_LANDMARK_SIZE, _b = MEDIAPIPE_FACE_LEFT_EYE_OUTER * MEDIAPIPE_LANDMARK_SIZE;
        // the middle between the eyes and their distance: the place of the head
        var _place = [(_p[_a] + _p[_b]) / 2 * _aspect, (_p[_a + 1] + _p[_b + 1]) / 2,
                      point_distance(_p[_a] * _aspect, _p[_a + 1], _p[_b] * _aspect, _p[_b + 1])];
        if (calibrating)
        {
            __calibrate_add(_g, _place, _time, _pause);
            return;
        }
        blinking = _g[2] < (calibrated ? __open * 0.6 : 0.15);
        if (!calibrated || blinking) return;
        // the outer corners of the eyes are about 9 cm apart: more than 4 cm aside, or 15% nearer or farther
        head_moved = point_distance(_place[0], _place[1], __place[0], __place[1]) > 0.45 * __place[2] || abs(_place[2] / __place[2] - 1) > 0.15;
        var _s = __where(__fit, _g[0], _g[1]);
        smoother.add(clamp(_s[0], -0.1, 1.1), clamp(_s[1], -0.1, 1.1), _time);
        x = clamp(smoother.x, 0, 1);
        y = clamp(smoother.y, 0, 1);
    }

    static __calibrate_add = function(_g, _place, _time, _pause)
    {
        if (__from < 0 || _pause > 500)
        {
            __from = _time;
            __across = [];
            __ups = [];
            __opens = [];
        }
        var _t = _time - __from;
        target_progress = clamp(_t / (settle_ms + sample_ms), 0, 0.99);
        if (_t < settle_ms) return;
        array_push(__across, _g[0]);
        array_push(__ups, _g[1]);
        array_push(__opens, _g[2]);
        if (_t < settle_ms + sample_ms || array_length(__opens) < 6) return;
        // leave out the frames of a blink
        var _open = __mediapipe_median(__opens, 0.7), _ca = [], _cu = [];
        for (var _i = 0; _i < array_length(__opens); _i++)
        {
            if (__opens[_i] < _open * 0.7) continue;
            array_push(_ca, __across[_i]);
            array_push(_cu, __ups[_i]);
        }
        array_push(__medians, { h: __mediapipe_median(_ca), v: __mediapipe_median(_cu), tx: target_x, ty: target_y, open: _open });
        array_push(__places, _place);
        target_number++;
        if (target_number == __learn && !__learn_now())
        {
            cancel();
            return;
        }
        if (target_number < target_count)
        {
            __next_target();
            return;
        }
        if (target_count > __learn) __measure();
        cancel();
        calibrated = true;
        calibration_ok = true;
        smoother.reset();
    }

    static __learn_now = function()
    {
        var _n = array_length(__medians);
        // the eyes have to turn with the dots: left dots against right dots, upper against lower
        var _l = [], _r = [], _t = [], _b = [], _opens = [];
        for (var _i = 0; _i < _n; _i++)
        {
            var _m = __medians[_i];
            array_push(_opens, _m.open);
            if (_m.tx < 0.4) array_push(_l, _m.h);
            else if (_m.tx > 0.6) array_push(_r, _m.h);
            if (_m.ty < 0.4) array_push(_t, _m.v);
            else if (_m.ty > 0.6) array_push(_b, _m.v);
        }
        // the player's left is the screen's left: "across" falls from left to right, "up" from top to bottom
        if (__mediapipe_median(_l) - __mediapipe_median(_r) < 3 || __mediapipe_median(_t) - __mediapipe_median(_b) < 1) return false;
        __open = __mediapipe_median(_opens);
        __fit = __fit_points(__medians, -1);
        if (__fit == undefined) return false;
        // without check dots: each dot judged by a fit that has not seen it
        var _miss = [];
        for (var _i = 0; _i < _n; _i++)
        {
            var _f = __fit_points(__medians, _i);
            if (_f == undefined) return false;
            array_push(_miss, __miss_of(_f, __medians[_i]));
        }
        __set_error(_miss);
        for (var _k = 0; _k < 3; _k++)
        {
            var _col = [];
            for (var _i = 0; _i < _n; _i++) array_push(_col, __places[_i][_k]);
            __place[_k] = __mediapipe_median(_col);
        }
        return true;
    }

    static __measure = function()
    {
        var _miss = [];
        for (var _i = __learn; _i < array_length(__medians); _i++) array_push(_miss, __miss_of(__fit, __medians[_i]));
        __set_error(_miss);
    }

    static __miss_of = function(_f, _m)
    {
        var _s = __where(_f, _m.h, _m.v);
        return [abs(_s[0] - _m.tx), abs(_s[1] - _m.ty)];
    }

    static __set_error = function(_miss)
    {
        error_x = 0;
        error_y = 0;
        worst_x = 0;
        worst_y = 0;
        var _n = array_length(_miss);
        for (var _i = 0; _i < _n; _i++)
        {
            error_x += _miss[_i][0] / _n;
            error_y += _miss[_i][1] / _n;
            worst_x = max(worst_x, _miss[_i][0]);
            worst_y = max(worst_y, _miss[_i][1]);
        }
    }

    /// Least squares with a small pull to 0: screen = a + b * h + c * v + d * h * v. skip: a dot to leave out
    static __fit_points = function(_all, _skip)
    {
        var _list = [], _hs = 0, _vs = 0, _sh = 0, _sv = 0;
        for (var _i = 0; _i < array_length(_all); _i++) if (_i != _skip) array_push(_list, _all[_i]);
        var _n = array_length(_list);
        for (var _i = 0; _i < _n; _i++)
        {
            _hs += _list[_i].h / _n;
            _vs += _list[_i].v / _n;
        }
        for (var _i = 0; _i < _n; _i++)
        {
            _sh += sqr(_list[_i].h - _hs) / _n;
            _sv += sqr(_list[_i].v - _vs) / _n;
        }
        var _out = { mh: _hs, mv: _vs, sh: max(0.01, sqrt(_sh)), sv: max(0.01, sqrt(_sv)), cx: undefined, cy: undefined };
        for (var _axis = 0; _axis < 2; _axis++)
        {
            var _a = [[0, 0, 0, 0], [0, 0.02 * _n, 0, 0], [0, 0, 0.02 * _n, 0], [0, 0, 0, 0.1 * _n]], _b = [0, 0, 0, 0];
            for (var _i = 0; _i < _n; _i++)
            {
                var _h = (_list[_i].h - _hs) / _out.sh, _v = (_list[_i].v - _vs) / _out.sv;
                var _t = [1, _h, _v, _h * _v], _want = _axis == 0 ? _list[_i].tx : _list[_i].ty;
                for (var _r = 0; _r < 4; _r++)
                {
                    for (var _c = 0; _c < 4; _c++) _a[_r][_c] += _t[_r] * _t[_c];
                    _b[_r] += _t[_r] * _want;
                }
            }
            var _x = __mediapipe_solve(_a, _b);
            if (_x == undefined) return undefined;
            if (_axis == 0) _out.cx = _x;
            else _out.cy = _x;
        }
        return _out;
    }

    static __where = function(_f, _across, _up)
    {
        var _h = (_across - _f.mh) / _f.sh, _v = (_up - _f.mv) / _f.sv;
        return [_f.cx[0] + _f.cx[1] * _h + _f.cx[2] * _v + _f.cx[3] * _h * _v, _f.cy[0] + _f.cy[1] * _h + _f.cy[2] * _v + _f.cy[3] * _h * _v];
    }
}

/// mediapipe_draw_gaze_calibration(gaze, x, y, width, height): the dot of a running calibration, over the area that
/// gaze.x and gaze.y will describe (best: the whole window). Its ring closes while it is measured.
function mediapipe_draw_gaze_calibration(_gaze, _x, _y, _w, _h)
{
    if (!_gaze.calibrating) return;
    var _px = _x + _gaze.target_x * _w, _py = _y + _gaze.target_y * _h, _r = lerp(34, 10, _gaze.target_progress);
    draw_set_colour(_gaze.checking ? c_aqua : c_yellow);
    draw_circle(_px, _py, _r, true);
    draw_circle(_px, _py, _r + 1, true);
    draw_circle(_px, _py, 8, false);
    draw_set_colour(c_black);
    draw_circle(_px, _py, 3, false);
    draw_set_colour(c_white);
}

// ---------------------------------------------------------------------------------------------------------------------
// Walking on the spot, jumping, crouching
// ---------------------------------------------------------------------------------------------------------------------

/// new MediaPipeWalker([on_event]): steps, speed, jump and crouch from a PoseLandmarker task. The camera has to see the
/// player from the shoulders to the knees, from the front.
///   listener:  body.update(_info);
///   Step:      body.step();  pos += body.pace * 8;  if (body.pressed(MediaPipeBodyAction.Jump)) ...
/// It calibrates itself while the player first stands still for a second; calibrate() does it again.
function MediaPipeWalker(_on_event = undefined) constructor
{
    on_event = _on_event;
    tracking = false;           // shoulders, hips and knees are seen
    calibrated = false;
    calibrating = true;         // stand still
    steps = 0;                  // all steps so far
    cadence = 0;                // steps per second
    pace = 0;                   // 0..1: cadence / run_cadence
    run_cadence = 3.5;
    height = 0;                 // how high the hips are above standing (negative: lower)
    // all in lengths of the trunk (shoulders to hips, about 50 cm)
    knee_press = 0.12;          // how much higher one knee is than the other
    knee_release = 0.06;
    jump_press = 0.14;
    jump_release = 0.07;
    crouch_press = 0.30;
    crouch_release = 0.17;

    __buttons = [new __MediaPipeButton(), new __MediaPipeButton(), new __MediaPipeButton()];
    __base = undefined;
    __samples = [];
    __cal_ms = 1000;
    __time = -1;
    __arrived = 0;
    __leg = 0;
    __last_leg = 0;
    __last_step = -1;
    __intervals = [];
    __low_time = -1;
    __jump_from = -1;
    __landed = -10000;
    __down_from = -1;

    static pressed = function(_action) { return __buttons[_action].was_pressed; }
    static held = function(_action) { return __buttons[_action].is_held; }
    static released = function(_action) { return __buttons[_action].was_released; }

    /// Learns how the player stands: still, upright, for that long
    static calibrate = function(_ms = 1000)
    {
        calibrating = true;
        __cal_ms = _ms;
        __samples = [];
        __stop();
    }

    /// Once per game step, before pressed() / held() / released()
    static step = function()
    {
        if (tracking && current_time - __arrived > 700) __lose();
        for (var _i = 0; _i < MediaPipeBodyAction.Count; _i++) __buttons[_i].advance();
    }

    /// From the task's listener, with every result
    static update = function(_info, _item = 0)
    {
        if (!_info.success) return;
        if (_info.item_count <= _item)
        {
            add_nothing(_info.timestamp);
            return;
        }
        var _u = __mediapipe_upright(_info, _item);
        add(_u.points, _u.aspect, _info.timestamp);
    }

    /// A result without a body
    static add_nothing = function(_time)
    {
        if (tracking && _time - __time > 400) __lose();
    }

    /// The same as update() with numbers from elsewhere: landmarks, width / height, time in ms
    static add = function(_p, _aspect, _time)
    {
        if (array_length(_p) < 33 * MEDIAPIPE_LANDMARK_SIZE || _time <= __time) return;
        var _sl = MEDIAPIPE_POSE_LEFT_SHOULDER * MEDIAPIPE_LANDMARK_SIZE, _sr = MEDIAPIPE_POSE_RIGHT_SHOULDER * MEDIAPIPE_LANDMARK_SIZE;
        var _hl = MEDIAPIPE_POSE_LEFT_HIP * MEDIAPIPE_LANDMARK_SIZE, _hr = MEDIAPIPE_POSE_RIGHT_HIP * MEDIAPIPE_LANDMARK_SIZE;
        var _kl = MEDIAPIPE_POSE_LEFT_KNEE * MEDIAPIPE_LANDMARK_SIZE, _kr = MEDIAPIPE_POSE_RIGHT_KNEE * MEDIAPIPE_LANDMARK_SIZE;
        var _al = MEDIAPIPE_POSE_LEFT_ANKLE * MEDIAPIPE_LANDMARK_SIZE, _ar = MEDIAPIPE_POSE_RIGHT_ANKLE * MEDIAPIPE_LANDMARK_SIZE;
        // + 3: visibility
        if (min(_p[_sl + 3], _p[_sr + 3], _p[_hl + 3], _p[_hr + 3], _p[_kl + 3], _p[_kr + 3]) < 0.5)
        {
            add_nothing(_time);
            return;
        }
        var _hip_y = (_p[_hl + 1] + _p[_hr + 1]) / 2, _shoulder_y = (_p[_sl + 1] + _p[_sr + 1]) / 2;
        var _trunk = point_distance((_p[_sl] + _p[_sr]) / 2 * _aspect, _shoulder_y, (_p[_hl] + _p[_hr]) / 2 * _aspect, _hip_y);
        if (_trunk < 0.02) return;
        var _dt = __time < 0 ? 0 : (_time - __time) / 1000;
        if (_dt > 0.5) __stop();
        __time = _time;
        __arrived = current_time;
        tracking = true;
        // ankle: the foot that is lower. knees: thigh against thigh, above 0 when the left knee is up; bending both
        // knees changes nothing
        var _now = { hip: _hip_y, shoulder: _shoulder_y, ankle: max(_p[_al + 1], _p[_ar + 1]), trunk: _trunk,
                     knees: (_p[_kr + 1] - _p[_hr + 1]) - (_p[_kl + 1] - _p[_hl + 1]), t: _time };
        if (calibrating)
        {
            __calibrate_add(_now);
            return;
        }
        var _rise = (__base.hip - _now.hip) / __base.trunk, _rise_s = (__base.shoulder - _now.shoulder) / __base.trunk;
        // feet that are not seen don't vote
        var _feet = min(_p[_al + 3], _p[_ar + 3]) >= 0.5 ? (__base.ankle - _now.ankle) / __base.trunk : 1;
        height = _rise;
        __judge_jump(_rise, _rise_s, _feet, _now);
        __judge_crouch(_rise, _rise_s, _time);
        __judge_steps((_now.knees - __base.knees) / __base.trunk, _time);

        // the player drifts about: follow slowly, but not while in the air or down
        if (__down_from < 0 && !__buttons[MediaPipeBodyAction.Jump].is_on && !__buttons[MediaPipeBodyAction.Crouch].is_on)
        {
            var _f = 1 - exp(-_dt / 1.2);
            __base.hip += (_now.hip - __base.hip) * _f;
            __base.shoulder += (_now.shoulder - __base.shoulder) * _f;
            __base.ankle += (_now.ankle - __base.ankle) * _f;
            __base.trunk += (_now.trunk - __base.trunk) * _f;
        }
    }

    static __put = function(_action, _on)
    {
        if (__buttons[_action].put(_on) && on_event != undefined) on_event(_action, _on);
    }

    static __judge_jump = function(_rise, _rise_s, _feet, _now)
    {
        if (__buttons[MediaPipeBodyAction.Jump].is_on)
        {
            // nobody flies for 1.2 s: then the player or the camera moved, and this is the new ground
            var _moved = _now.t - __jump_from > 1200;
            if (_rise >= jump_release && !_moved) return;
            __put(MediaPipeBodyAction.Jump, false);
            __landed = _now.t;
            if (_moved)
            {
                _now.knees = __base.knees;
                __base = _now;
            }
            return;
        }
        if (_rise < 0.05) __low_time = _now.t;
        // up fast, with hips, shoulders and both feet
        if (_rise > jump_press && _rise_s > jump_press && _feet > jump_press * 0.5 && __low_time >= 0 && _now.t - __low_time < 400)
        {
            __jump_from = _now.t;
            __down_from = -1;
            __put(MediaPipeBodyAction.Crouch, false);
            __put(MediaPipeBodyAction.Jump, true);
        }
    }

    static __judge_crouch = function(_rise, _rise_s, _time)
    {
        if (__buttons[MediaPipeBodyAction.Crouch].is_on)
        {
            if (-_rise >= crouch_release) return;
            __put(MediaPipeBodyAction.Crouch, false);
            __down_from = -1;
            return;
        }
        // hips and shoulders together: bending forward lowers only the shoulders. Landing bends the knees too
        if (-_rise < crouch_press * 0.6 || -_rise_s < crouch_press * 0.6 || _time - __landed < 350)
        {
            __down_from = -1;
            return;
        }
        if (__down_from < 0) __down_from = _time;
        if (-_rise >= crouch_press && -_rise_s >= crouch_press * 0.8 && _time - __down_from >= 120) __put(MediaPipeBodyAction.Crouch, true);
        else if (_time - __down_from > 1500) __down_from = -1;
    }

    static __judge_steps = function(_knees, _time)
    {
        __put(MediaPipeBodyAction.Step, false);
        if (__last_step >= 0 && _time - __last_step > (cadence > 0 ? clamp(1600 / cadence, 600, 1500) : 1500)) __stop();
        if (__buttons[MediaPipeBodyAction.Jump].is_on) return;
        if (__leg != 0)
        {
            if (_knees * __leg >= knee_release) return;
            __leg = 0;
        }
        if (abs(_knees) < knee_press) return;
        __leg = sign(_knees);
        // walking takes both legs in turn: lifting one leg, also again and again, is no step
        if (__leg == -__last_leg && _time - __last_step >= 150)
        {
            steps += array_length(__intervals) == 0 ? 2 : 1;
            array_push(__intervals, _time - __last_step);
            if (array_length(__intervals) > 4) array_delete(__intervals, 0, 1);
            var _sum = 0;
            for (var _i = 0; _i < array_length(__intervals); _i++) _sum += __intervals[_i];
            cadence = 1000 * array_length(__intervals) / _sum;
            pace = clamp(cadence / run_cadence, 0, 1);
            __put(MediaPipeBodyAction.Step, true);
        }
        else __stop();
        __last_leg = __leg;
        __last_step = _time;
    }

    static __stop = function()
    {
        cadence = 0;
        pace = 0;
        __intervals = [];
        __last_leg = 0;
        __last_step = -1;
    }

    static __lose = function()
    {
        tracking = false;
        __stop();
        __leg = 0;
        __down_from = -1;
        __low_time = -1;
        for (var _i = 0; _i < MediaPipeBodyAction.Count; _i++) __put(_i, false);
    }

    static __calibrate_add = function(_now)
    {
        for (var _i = 0; _i < MediaPipeBodyAction.Count; _i++) __put(_i, false);
        array_push(__samples, _now);
        var _n = array_length(__samples), _hips = [], _shoulders = [], _ankles = [], _trunks = [], _knees = [];
        for (var _i = 0; _i < _n; _i++)
        {
            var _s = __samples[_i];
            array_push(_hips, _s.hip);
            array_push(_shoulders, _s.shoulder);
            array_push(_ankles, _s.ankle);
            array_push(_trunks, _s.trunk);
            array_push(_knees, _s.knees);
        }
        // whoever moves starts the second again
        if (max(__mediapipe_median(_hips, 1) - __mediapipe_median(_hips, 0), __mediapipe_median(_knees, 1) - __mediapipe_median(_knees, 0)) > 0.12 * _now.trunk)
        {
            __samples = [_now];
            return;
        }
        if (_now.t - __samples[0].t < __cal_ms || _n < 6) return;
        __base = { hip: __mediapipe_median(_hips), shoulder: __mediapipe_median(_shoulders), ankle: __mediapipe_median(_ankles),
                   trunk: __mediapipe_median(_trunks), knees: __mediapipe_median(_knees), t: 0 };
        __samples = [];
        __leg = 0;
        calibrating = false;
        calibrated = true;
    }
}
