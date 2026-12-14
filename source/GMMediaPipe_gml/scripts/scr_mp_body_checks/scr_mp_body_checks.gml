// GMMediaPipe demo: the self-test of MediaPipeFaceActions, MediaPipeGaze and MediaPipeWalker, with made-up players
// (scr_mp_synth) and, at the end, with the photos of the project through the real models.

/// Plays a made-up face or body into a tracker for some ms, at some pictures per second. change(player, part 0..1,
/// seconds) sets what the player does at that moment.
function MpPlayback(_tracker, _player, _fps) constructor
{
    tracker = _tracker;
    player = _player;
    fps_in = _fps;
    time = 1000;
    events = [];

    static play = function(_ms, _change = undefined)
    {
        var _n = max(1, round(_ms * fps_in / 1000));
        for (var _i = 1; _i <= _n; _i++)
        {
            time += 1000 / fps_in;
            if (_change != undefined) _change(player, _i / _n, _i / fps_in);
            send();
        }
    }

    static send = function()
    {
        if (is_instanceof(tracker, MediaPipeFaceActions)) tracker.add(player.shapes(), player.landmarks(), MP_SYNTH_ASPECT, time);
        else tracker.add(player.landmarks(), MP_SYNTH_ASPECT, time);
    }

    static note = function(_action, _down) { array_push(events, (_down ? "+" : "-") + string(_action)); }
    static take = function()
    {
        var _s = "";
        for (var _i = 0; _i < array_length(events); _i++) _s += events[_i] + " ";
        events = [];
        return _s;
    }
}

function __mp_face_playback(_fps)
{
    var _face = new MediaPipeFaceActions();
    var _run = new MpPlayback(_face, new MpFace(), _fps);
    _face.on_event = method(_run, _run.note);
    return _run;
}

/// 0 to 1 and back, with a flat top
function __mp_bump(_k) { return clamp(min(_k, 1 - _k) * 5, 0, 1); }

function mp_check_face_actions()
{
    static _moves = [
        ["smile", MediaPipeFaceAction.Smile, function(_f, _k) { _f.smile = lerp(0.01, 0.85, __mp_bump(_k)); }],
        ["open mouth", MediaPipeFaceAction.MouthOpen, function(_f, _k) { _f.jaw = lerp(0.01, 0.65, __mp_bump(_k)); }],
        ["left blink", MediaPipeFaceAction.BlinkLeft, function(_f, _k) { _f.blink_l = lerp(0.08, 0.7, __mp_bump(_k)); _f.blink_r = lerp(0.08, 0.25, __mp_bump(_k)); }],
        ["right blink", MediaPipeFaceAction.BlinkRight, function(_f, _k) { _f.blink_r = lerp(0.08, 0.7, __mp_bump(_k)); _f.blink_l = lerp(0.08, 0.25, __mp_bump(_k)); }],
        ["eyes closed", MediaPipeFaceAction.EyesClosed, function(_f, _k) { _f.blink_l = lerp(0.08, 0.7, __mp_bump(_k)); _f.blink_r = _f.blink_l; }],
        ["raised eyebrows", MediaPipeFaceAction.BrowsUp, function(_f, _k) { _f.brows = lerp(0.04, 0.8, __mp_bump(_k)); }],
        ["kiss", MediaPipeFaceAction.Kiss, function(_f, _k) { _f.pucker = lerp(0.05, 0.96, __mp_bump(_k)); }],
        ["tilt left", MediaPipeFaceAction.TiltLeft, function(_f, _k) { _f.roll = 24 * __mp_bump(_k); }],
        ["tilt right", MediaPipeFaceAction.TiltRight, function(_f, _k) { _f.roll = -24 * __mp_bump(_k); }],
        ["nod", MediaPipeFaceAction.Nod, function(_f, _k) { _f.pitch = -13 * abs(dsin(_k * 360)); }],
        ["shake", MediaPipeFaceAction.Shake, function(_f, _k) { _f.yaw = 18 * dsin(_k * 720); }],
    ];
    var _calm = function(_f, _k) {};
    // the angles of a head we turned ourselves
    var _f = new MpFace();
    _f.noise = 0;
    _f.yaw = 20;
    _f.pitch = -10;
    _f.roll = 0;
    var _a = mediapipe_head_angles(_f.landmarks(), MP_SYNTH_ASPECT);
    mp_check("head angles", abs(_a[0] - 20) < 3 && abs(_a[1] - MEDIAPIPE_HEAD_PITCH_OFFSET + 10) < 3 && abs(_a[2]) < 5, string(_a));

    var _rates = [30, 12];
    for (var _r = 0; _r < 2; _r++)
    {
        var _run = __mp_face_playback(_rates[_r]);
        _run.tracker.calibrate();
        // a blink while calibrating does no harm
        _run.play(1300, function(_p, _k) { _p.blink_l = _k > 0.4 && _k < 0.5 ? 0.7 : 0.08; _p.blink_r = _p.blink_l; });
        mp_check("face calibrated, " + string(_rates[_r]) + " pictures/s", _run.tracker.calibrated && !_run.tracker.calibrating && _run.take() == "");
        for (var _m = 0; _m < array_length(_moves); _m++)
        {
            _run.play(1000, _moves[_m][2]);
            _run.play(800, _calm);
            var _id = string(_moves[_m][1]);
            mp_check_eq(_moves[_m][0] + ", " + string(_rates[_r]) + " pictures/s", _run.take(), "+" + _id + " -" + _id + " ");
        }
    }

    // false alarms: none of these is an action
    static _harmless = [
        ["natural blinks", 5000, function(_p, _k, _t) { _p.blink_l = frac(_t) < 0.15 ? 0.75 : 0.08; _p.blink_r = frac(_t) < 0.12 ? 0.75 : 0.08; }],
        ["talking", 6000, function(_p, _k, _t) { _p.jaw = 0.14 + 0.13 * dsin(_t * 1440); _p.pucker = 0.25 + 0.25 * dsin(_t * 900); _p.smile = 0.15 + 0.1 * dsin(_t * 400); }],
        ["looking around", 6000, function(_p, _k, _t) { _p.yaw = 22 * dsin(_t * 90); _p.pitch = 8 * dsin(_t * 60); }],
        ["a glance at the keyboard", 1600, function(_p, _k, _t) { _p.pitch = -22 * __mp_bump(_k); _p.blink_l = lerp(0.08, 0.55, __mp_bump(_k)); _p.blink_r = _p.blink_l; }],
        ["a look to the side with half a face", 2000, function(_p, _k, _t) { _p.yaw = 35 * __mp_bump(_k); _p.blink_l = lerp(0.08, 0.75, __mp_bump(_k)); }],
        ["diagonal head circles", 3000, function(_p, _k, _t) { _p.yaw = 14 * dsin(_t * 540); _p.pitch = 14 * dcos(_t * 540) - 14; }],
        ["a small smile", 1500, function(_p, _k, _t) { _p.smile = 0.3 * __mp_bump(_k); }],
        ["leaning a little", 2000, function(_p, _k, _t) { _p.roll = 10 * dsin(_k * 360); }],
    ];
    var _run = __mp_face_playback(30);
    _run.tracker.calibrate();
    _run.play(1300, _calm);
    _run.take();
    for (var _h = 0; _h < array_length(_harmless); _h++)
    {
        _run.player = new MpFace();
        _run.play(_harmless[_h][1], _harmless[_h][2]);
        _run.player = new MpFace();
        _run.play(800, _calm);
        mp_check_eq("no false alarm: " + _harmless[_h][0], _run.take(), "");
    }
    // a value that trembles where a press starts
    _run.play(3000, function(_p, _k, _t) { _p.smile = _k > 0.95 ? 0.01 : 0.42 + 0.05 * mp_noise(); });
    _run.play(500, _calm);
    mp_check_eq("hysteresis: a trembling smile is one press", _run.take(), "+0 -0 ");

    // buttons, as a game reads them
    var _face = _run.tracker, _smile = MediaPipeFaceAction.Smile;
    _face.step();
    _run.play(400, function(_p) { _p.smile = 0.9; });
    _face.step();
    var _one = _face.pressed(_smile) && _face.held(_smile) && !_face.released(_smile);
    _run.play(40);
    _face.step();
    var _two = !_face.pressed(_smile) && _face.held(_smile);
    _run.play(200, function(_p) { _p.smile = 0; });
    _face.step();
    var _three = !_face.held(_smile) && _face.released(_smile);
    _face.step();
    mp_check("pressed, held, released", _one && _two && _three && !_face.released(_smile), string(_one) + string(_two) + string(_three));
    mp_check_near("amount of a full smile is 1 or more", clamp(_face.amount(_smile), 0, 1), 0, 0.05);
    _run.take();
    _run.play(400, function(_p) { _p.smile = 0.9; });
    _face.add_nothing(_run.time + 100);
    var _still = _face.tracking;
    _face.add_nothing(_run.time + 400);
    mp_check("a lost face lets go", _still && !_face.tracking && _run.take() == "+0 -0 ");

    // a player who always pouts, and one who hardly smiles
    _run = __mp_face_playback(30);
    _run.player.pucker = 0.55;
    _run.tracker.calibrate();
    _run.play(1300, _calm);
    _run.play(2000, function(_p) { _p.pucker = 0.6; });
    mp_check_eq("calibration: a pouting player is not kissing", _run.take(), "");
    _run.play(800, function(_p) { _p.pucker = 0.98; });
    mp_check_eq("calibration: the same player kisses", _run.take(), "+6 ");
    _run = __mp_face_playback(30);
    _run.tracker.calibrate();
    _run.play(1300, _calm);
    _run.play(800, function(_p) { _p.smile = 0.3; });
    var _before = _run.take();
    _run.tracker.calibrate_action(_smile);
    _run.play(1300, _calm);
    _run.play(300, _calm);
    mp_check("calibrate_action: a weak smile counts for this player", _run.tracker.calibration_ok && _before == "" && _run.take() == "+0 ");
    _run.tracker.calibrate_action(MediaPipeFaceAction.BrowsUp);
    _run.play(1300, _calm);
    mp_check("calibrate_action: nothing happened", !_run.tracker.calibration_ok && !_run.tracker.calibrate_action(MediaPipeFaceAction.Nod));
    // mirrored pictures
    _run = __mp_face_playback(30);
    _run.tracker.swap_sides = true;
    _run.play(800, function(_p) { _p.blink_l = 0.75; });
    mp_check_eq("swap_sides", _run.take(), "+3 ");
}

function mp_check_gaze()
{
    var _f = new MpFace();
    _f.noise = 0;
    _f.look_h = 12;
    _f.look_v = -8;
    var _g = mediapipe_gaze_angles(_f.landmarks(), MP_SYNTH_ASPECT);
    mp_check("gaze angles", abs(_g[0] - 12) < 2.5 && abs(_g[1] - MEDIAPIPE_HEAD_PITCH_OFFSET + 8) < 2.5, string(_g));

    var _counts = [9, 5];
    for (var _c = 0; _c < 2; _c++)
    {
        var _name = string(_counts[_c]) + " dots";
        var _run = new MpPlayback(new MediaPipeGaze(), new MpFace(), 20), _gaze = _run.tracker;
        _gaze.calibrate(_counts[_c]);
        __mp_gaze_calibrate(_run);
        mp_check("gaze calibrated, " + _name, _gaze.calibrated && _gaze.calibration_ok && !_gaze.calibrating);
        // places it has never seen
        var _ex = 0, _ey = 0, _n = 12;
        for (var _i = 0; _i < _n; _i++)
        {
            var _tx = 0.1 + 0.8 * frac(_i * 0.618), _ty = 0.1 + 0.8 * frac(_i * 0.381 + 0.2);
            _run.player.look_at_screen(_tx, _ty);
            _run.play(1200);
            _ex += abs(_gaze.x - _tx) / _n;
            _ey += abs(_gaze.y - _ty) / _n;
        }
        mp_log("info gaze of the made-up player, " + _name + ": mean error " + string(_ex) + " x " + string(_ey) + " of the screen; the calibration said " + string(_gaze.error_x) + " x " + string(_gaze.error_y));
        mp_check("gaze lands near new places, " + _name, _ex < 0.1 && _ey < 0.15, string(_ex) + " " + string(_ey));
        if (_c > 0) break;
        // a blink must not throw the pointer
        _run.player.look_at_screen(0.8, 0.3);
        _run.play(1500);
        var _x = _gaze.x, _y = _gaze.y;
        _run.play(300, function(_p) { _p.blink_l = 0.85; _p.blink_r = 0.85; _p.look_v = -30; });
        mp_check("a blink keeps the gaze where it was", _gaze.blinking && _gaze.x == _x && _gaze.y == _y);
        _run.player = new MpFace();
        _run.player.look_at_screen(0.5, 0.5);
        _run.play(300);
        mp_check("the head is where it was", !_gaze.head_moved && !_gaze.blinking);
        _run.player.at_x = 0.65;
        _run.play(300);
        mp_check("head_moved: aside", _gaze.head_moved);
        _run.player.at_x = 0.5;
        _run.player.size = 1.3;
        _run.play(300);
        mp_check("head_moved: nearer", _gaze.head_moved);
    }
    // eyes that don't follow the dots give no calibration
    _run = new MpPlayback(new MediaPipeGaze(), new MpFace(), 20);
    _run.tracker.calibrate(5, false);
    _run.play(12000);
    mp_check("gaze: eyes that ignore the dots are refused", !_run.tracker.calibrating && !_run.tracker.calibration_ok && !_run.tracker.calibrated);
}

/// The made-up player follows the dots, a little late, and blinks now and then
function __mp_gaze_calibrate(_run)
{
    for (var _i = 0; _i < 1200 && _run.tracker.calibrating; _i++)
    {
        var _gaze = _run.tracker;
        if (_gaze.target_progress > 0.15 || _i < 4) _run.player.look_at_screen(_gaze.target_x + 0.02 * mp_noise(), _gaze.target_y + 0.02 * mp_noise());
        _run.player.blink_l = _i mod 60 < 3 ? 0.8 : 0.08;
        _run.player.blink_r = _run.player.blink_l;
        _run.play(50);
    }
    _run.player.blink_l = 0.08;
    _run.player.blink_r = 0.08;
}

function __mp_body_playback(_fps)
{
    var _body = new MediaPipeWalker();
    var _run = new MpPlayback(_body, new MpBody(), _fps);
    _body.on_event = method(_run, _run.note);
    return _run;
}

function mp_check_walker()
{
    var _rates = [30, 15];
    for (var _r = 0; _r < 2; _r++)
    {
        var _name = ", " + string(_rates[_r]) + " pictures/s";
        var _run = __mp_body_playback(_rates[_r]), _body = _run.tracker;
        _run.play(1500, function(_p, _k, _t) { _p.march(_t, 2); });
        var _early = _body.calibrated;
        _run.player = new MpBody();
        _run.play(1300);
        mp_check("body calibrates only while standing still" + _name, !_early && _body.calibrated && _body.steps == 0);
        // 10 steps, 2 per second
        _run.play(5000, function(_p, _k, _t) { _p.march(_t, 2); });
        mp_check_eq("10 steps" + _name, _body.steps, 10);
        mp_check_near("2 steps per second" + _name, _body.cadence, 2, 0.25);
        _run.player = new MpBody();
        _run.play(1600);
        mp_check("standing again: speed 0" + _name, _body.pace == 0 && _body.cadence == 0);
        _body.steps = 0;
        _run.play(3000, function(_p, _k, _t) { _p.march(_t, 4); });
        mp_check("running is faster" + _name, _body.pace == 1 && abs(_body.steps - 12) <= 1, string(_body.pace) + " " + string(_body.steps));
        _run.player = new MpBody();
        _run.play(1500);
        _run.take();
        // jumps: a short dip, 0.45 s in the air, a soft landing
        _run.play(2400, function(_p, _k, _t)
        {
            var _u = frac(_t / 1.2) * 1.2;
            _p.drop = _u < 0.2 ? 0.2 * dsin(_u / 0.2 * 180) : (_u > 0.65 && _u < 0.85 ? 0.3 * dsin((_u - 0.65) / 0.2 * 180) : 0);
            _p.rise = _u >= 0.2 && _u <= 0.65 ? 0.45 * dsin((_u - 0.2) / 0.45 * 180) : 0;
        });
        mp_check_eq("two jumps" + _name, _run.take(), "+1 -1 +1 -1 ");
        _run.player = new MpBody();
        _run.play(800);
        _run.play(2500, function(_p, _k, _t) { _p.drop = 0.5 * __mp_bump(_k); });
        mp_check_eq("crouch" + _name, _run.take(), "+2 -2 ");
        mp_check("crouching and jumping are no steps" + _name, abs(_body.steps - 12) <= 1, string(_body.steps));
    }

    static _harmless = [
        ["standing with trembling landmarks", 5000, function(_p, _k, _t) { _p.noise = 0.006; }],
        ["standing on one leg", 3000, function(_p, _k, _t) { _p.lift_l = 0.4 * __mp_bump(_k); }],
        ["lifting the same knee again and again", 5000, function(_p, _k, _t) { _p.lift_l = 0.35 * max(0, dsin(_t * 360)); }],
        ["bending forward", 2500, function(_p, _k, _t) { _p.bend = 0.6 * __mp_bump(_k); }],
        ["swaying", 5000, function(_p, _k, _t) { _p.sway = 0.4 * dsin(_t * 200); _p.lift_l = 0.04 * max(0, dsin(_t * 200)); _p.lift_r = 0.04 * max(0, -dsin(_t * 200)); }],
        ["coming nearer", 2500, function(_p, _k, _t) { _p.size = 1 + 0.25 * _k; }],
        ["going back", 2500, function(_p, _k, _t) { _p.size = 1.25 - 0.25 * _k; }],
        ["standing on tiptoe", 2000, function(_p, _k, _t) { _p.rise = 0.11 * __mp_bump(_k); }],
        ["small bends of the knees", 4000, function(_p, _k, _t) { _p.drop = 0.12 * abs(dsin(_t * 180)); }],
    ];
    var _run = __mp_body_playback(30);
    _run.play(1300);
    for (var _h = 0; _h < array_length(_harmless); _h++)
    {
        _run.play(_harmless[_h][1], _harmless[_h][2]);
        var _size = _run.player.size;
        _run.player = new MpBody();
        _run.player.size = _size;
        _run.play(1500);
        mp_check_eq("no false alarm: " + _harmless[_h][0], _run.take() + string(_run.tracker.steps), "0");
    }
    _run.play(1000, function(_p, _k, _t) { _p.drop = 0.5 * min(1, _k * 3); });
    _run.play(600, function(_p) { _p.show_knees = 0.2; });
    mp_check("hidden knees: not tracked, crouch released", !_run.tracker.tracking && _run.take() == "+2 -2 ");
}

// ---------------------------------------------------------------------------------------------------------------------
// The photos of the project, through the real models
// ---------------------------------------------------------------------------------------------------------------------

/// The face of spr_mp_thumb, big, turned by some degrees (counter-clockwise); eyes: where to paint the irises, as parts
/// of half an eye's width [across, down] (undefined: the photo as it is). webcam: [x, y, degrees, size], the same picture
/// drawn small into a 640 x 480 one, as a webcam sees somebody at a desk
function __mp_face_picture(_face_task, _turn, _eyes = undefined, _webcam = undefined)
{
    static _surface = -1;
    static _small = -1;
    static _known = undefined;      // the landmarks of the photo as it is
    if (!surface_exists(_surface)) _surface = surface_create(640, 640);
    // the head is in the upper middle of the photo
    var _zoom = 640 / (sprite_get_height(spr_mp_thumb) * 0.55), _fx = sprite_get_width(spr_mp_thumb) * 0.5, _fy = sprite_get_height(spr_mp_thumb) * 0.27;
    surface_set_target(_surface);
    draw_clear_alpha(c_gray, 1);
    gpu_set_tex_filter(true);
    var _c = dcos(_turn), _s = dsin(_turn);
    draw_sprite_ext(spr_mp_thumb, 0, 320 - (_fx * _c + _fy * _s) * _zoom, 320 - (_fy * _c - _fx * _s) * _zoom, _zoom, _zoom, _turn, c_white, 1);
    gpu_set_tex_filter(false);
    if (_eyes != undefined && _known != undefined)
    {
        var _pairs = [[33, 133, 159, 145], [362, 263, 386, 374]];
        for (var _e = 0; _e < 2; _e++)
        {
            var _q = [];
            for (var _k = 0; _k < 4; _k++) array_push(_q, _known[_pairs[_e][_k] * 5] * 640, _known[_pairs[_e][_k] * 5 + 1] * 640);
            var _mx = (_q[0] + _q[2]) / 2, _my = (_q[5] + _q[7]) / 2, _half = point_distance(_q[0], _q[1], _q[2], _q[3]) / 2, _tall = max(_half * 0.3, abs(_q[7] - _q[5]) / 2);
            draw_set_colour(make_colour_rgb(225, 215, 210));
            draw_ellipse(_mx - _half * 0.85, _my - _tall, _mx + _half * 0.85, _my + _tall, false);
            draw_set_colour(make_colour_rgb(50, 35, 30));
            draw_circle(_mx + _eyes[0] * _half, _my + _eyes[1] * _half, _half * 0.3, false);
        }
        draw_set_colour(c_white);
    }
    surface_reset_target();
    var _picture = _surface;
    if (_webcam != undefined)
    {
        if (!surface_exists(_small)) _small = surface_create(640, 480);
        var _wc = dcos(_webcam[2]) * 320 * _webcam[3], _ws = dsin(_webcam[2]) * 320 * _webcam[3];
        surface_set_target(_small);
        draw_clear_alpha(c_gray, 1);
        gpu_set_tex_filter(true);
        draw_surface_ext(_surface, _webcam[0] - _wc - _ws, _webcam[1] - _wc + _ws, _webcam[3], _webcam[3], _webcam[2], c_white, 1);
        gpu_set_tex_filter(false);
        surface_reset_target();
        _picture = _small;
    }
    var _r = mediapipe_detect_surface(_face_task, _picture);
    if (_r <= 0 || mediapipe_result_get_info(_r).item_count < 1) return undefined;
    var _out = { points: mediapipe_result_array(_r, MediaPipeData.Landmarks), shapes: mediapipe_result_array(_r, MediaPipeData.Blendshapes), transform: mediapipe_result_array(_r, MediaPipeData.Transform) };
    if (_turn == 0 && _eyes == undefined) _known = _out.points;
    return _out;
}

/// How well the real model sees where painted eyes look: a whole calibration and 20 new places, on webcam-sized pictures
/// in which the head moves a little. A person adds more: eyes and lids that differ, light, glasses, a head that turns.
function mp_measure_gaze(_face_task)
{
    var _gaze = new MediaPipeGaze(), _t = 0, _pictures = 0, _lost = 0, _face_px = 0;
    var _paint = function(_task, _sx, _sy)
    {
        // the eye angles for a 34 x 19 cm screen from 55 cm, the camera over it; the head stays straight
        var _h = darctan2((0.5 - _sx) * 34, 55), _v = darctan2(_sy * 19 + 1, 55);
        return __mp_face_picture(_task, 0, [dsin(_h) / 1.2, (dsin(_v) - 0.17) / 1.2], [320 + 3 * mp_noise(), 220 + 3 * mp_noise(), 1.5 * mp_noise(), 0.42 * (1 + 0.01 * mp_noise())]);
    };
    _gaze.settle_ms = 100;
    _gaze.sample_ms = 800;
    _gaze.calibrate(9);
    while (_gaze.calibrating && _pictures < 200)
    {
        var _e = _paint(_face_task, _gaze.target_x, _gaze.target_y);
        _pictures++;
        _t += 150;
        if (_e == undefined) _lost++;
        else
        {
            _gaze.add(_e.points, 640 / 480, _t);
            _face_px = (_e.points[263 * 5] - _e.points[33 * 5]) * 640;
        }
    }
    if (!mp_check("painted eyes: calibration", _gaze.calibration_ok && _lost < 5, "lost " + string(_lost))) return;
    var _dx = [], _dy = [], _right = 0, _n = 20;
    for (var _i = 0; _i < _n; _i++)
    {
        var _sx = 0.08 + 0.84 * frac(_i * 0.618), _sy = 0.08 + 0.84 * frac(_i * 0.381 + 0.2);
        repeat (8)
        {
            var _e = _paint(_face_task, _sx, _sy);
            _t += 150;
            if (_e != undefined) _gaze.add(_e.points, 640 / 480, _t);
        }
        array_push(_dx, abs(_gaze.x - _sx));
        array_push(_dy, abs(_gaze.y - _sy));
        if (floor(min(_gaze.x, 0.999) * 3) == floor(_sx * 3) && (_gaze.y > 0.5) == (_sy > 0.5)) _right++;
    }
    var _mx = 0, _my = 0;
    for (var _i = 0; _i < _n; _i++)
    {
        _mx += _dx[_i] / _n;
        _my += _dy[_i] / _n;
    }
    mp_log("info painted eyes, " + string(round(_face_px)) + " pixels between the outer corners: mean error " + string(_mx) + " x " + string(_my) + " of the screen, 90% under "
           + string(__mediapipe_median(_dx, 0.9)) + " x " + string(__mediapipe_median(_dy, 0.9)) + "; the calibration said " + string(_gaze.error_x) + " x " + string(_gaze.error_y)
           + "; right one of 6 fields " + string(_right) + " of " + string(_n));
    mp_check("painted eyes: the gaze lands near new places", _mx < 0.15 && _my < 0.3, string(_mx) + " " + string(_my));
}

function mp_check_body_pictures(_tasks)
{
    var _slow = os_browser != browser_not_a_browser || os_type == os_android || os_type == os_ios;
    var _straight = __mp_face_picture(_tasks.face, 0), _left = __mp_face_picture(_tasks.face, -22), _right = __mp_face_picture(_tasks.face, 22);
    if (mp_check("face pictures: straight and turned", _straight != undefined && _left != undefined && _right != undefined))
    {
        // the matrix of the model against our angles: its third column points out of the face (x right, y up, z to the camera)
        var _all = [_straight, _left, _right], _worst = 0;
        for (var _i = 0; _i < 3; _i++)
        {
            var _m = _all[_i].transform, _a = mediapipe_head_angles(_all[_i].points, 1);
            var _b = [darctan2(_m[8], _m[10]), darcsin(clamp(_m[9], -1, 1)), darctan2(-_m[1], _m[0])];
            mp_log("info head angles " + string(_a) + ", from the model's matrix " + string(_b));
            _worst = max(_worst, abs(_a[0] - _b[0]), abs(_a[1] - _b[1]), abs(_a[2] - _b[2]));
        }
        mp_check("head angles agree with the model's matrix", _worst < 12, string(_worst));
        // the same photo, leaning: tilt left, then tilt right
        var _face = new MediaPipeFaceActions(), _t = 0;
        _face.calibrate(300);
        repeat (12) _face.add(_straight.shapes, _straight.points, 1, ++_t * 40);
        repeat (5) _face.add(_left.shapes, _left.points, 1, ++_t * 40);
        _face.step();
        var _l = _face.pressed(MediaPipeFaceAction.TiltLeft) && !_face.held(MediaPipeFaceAction.TiltRight);
        repeat (5) _face.add(_right.shapes, _right.points, 1, ++_t * 40);
        _face.step();
        mp_check("photo turned by 22 degrees: tilt left, then tilt right", _l && _face.released(MediaPipeFaceAction.TiltLeft) && _face.pressed(MediaPipeFaceAction.TiltRight), string(_face.roll));
    }
    // painted eyes: does the model's iris follow, and to the side we expect?
    var _across = [], _places = [[-0.35, 0], [0, 0], [0.35, 0]];
    for (var _i = 0; _i < 3; _i++)
    {
        var _e = __mp_face_picture(_tasks.face, 0, _places[_i]);
        array_push(_across, _e == undefined ? 0 : mediapipe_gaze_angles(_e.points, 1)[0]);
    }
    mp_log("info painted eyes: right, middle, left = " + string(_across));
    mp_check("painted eyes: the gaze follows them", _across[1] - _across[0] > 4 && _across[2] - _across[1] > 4, string(_across));

    if (!_slow) mp_measure_gaze(_tasks.face);

    // the man in the photo with the dogs smiles with teeth, the woman doesn't smile
    var _r = mediapipe_detect_sprite(_tasks.face, spr_mp_dogs), _smiles = [];
    if (mp_check("smiling face found", _r > 0 && mediapipe_result_get_info(_r).item_count == 1) && _straight != undefined)
    {
        var _shapes = mediapipe_result_array(_r, MediaPipeData.Blendshapes), _points = mediapipe_result_array(_r, MediaPipeData.Landmarks);
        var _pair = [[_shapes, _points], [_straight.shapes, _straight.points]];
        for (var _i = 0; _i < 2; _i++)
        {
            var _face = new MediaPipeFaceActions(), _t = 0;
            repeat (6) _face.add(_pair[_i][0], _pair[_i][1], 1, ++_t * 40);
            _face.step();
            array_push(_smiles, _face.held(MediaPipeFaceAction.Smile));
            mp_log("info photo " + string(_i) + ": smile " + string(_face.amount(MediaPipeFaceAction.Smile)) + ", mouth " + string(_face.amount(MediaPipeFaceAction.MouthOpen)) + ", brows " + string(_face.amount(MediaPipeFaceAction.BrowsUp)) + ", kiss " + string(_face.amount(MediaPipeFaceAction.Kiss)));
        }
        mp_check("photos: a smile and no smile", _smiles[0] && !_smiles[1]);
    }
    // a real body on one leg: seen, but neither a step nor a jump nor a crouch
    _r = mediapipe_detect_sprite(_tasks.pose, spr_mp_yoga);
    if (mp_check("body picture", _r > 0 && mediapipe_result_get_info(_r).item_count == 1))
    {
        var _body = new MediaPipeWalker(), _p = mediapipe_result_array(_r, MediaPipeData.Landmarks), _t = 0;
        var _aspect = sprite_get_width(spr_mp_yoga) / sprite_get_height(spr_mp_yoga);
        repeat (60) _body.add(_p, _aspect, ++_t * 40);
        _body.step();
        mp_check("photo: a body on one leg is tracked and does nothing", _body.tracking && _body.calibrated && _body.steps == 0 && !_body.held(MediaPipeBodyAction.Jump) && !_body.held(MediaPipeBodyAction.Crouch));
    }
}
