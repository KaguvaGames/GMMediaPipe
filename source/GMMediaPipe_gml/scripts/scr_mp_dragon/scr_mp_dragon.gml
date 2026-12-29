// The page "Be the dragon": a dragon copies the face that GMMediaPipe finds. Without a camera an actor plays in front of a pretend one: he is
// worked out by the shader shd_mp_dragon, and MediaPipe really looks at that picture, it is told nothing. With a camera, it is you.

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

/// One of the two pictures of the shader on the surface that is the target now. _f: a struct with the face
function mp_dragon_draw(_who, _w, _h, _time, _near, _f, _fire, _wings)
{
    var _set = function(_name, _a, _b, _c, _d) { shader_set_uniform_f(shader_get_uniform(shd_mp_dragon, _name), _a, _b, _c, _d); };
    shader_set(shd_mp_dragon);
    _set("u_view", _w / _h, _time, _who, _near);
    _set("u_talk", _f.open, _f.shut_right, _f.brows, _f.shut_left);
    _set("u_more", _f.smile, _f.kiss, _fire, _wings);
    _set("u_head", degtorad(_f.yaw), degtorad(_f.pitch), degtorad(_f.roll), 0);
    gpu_set_blendenable(false);
    draw_primitive_begin_texture(pr_trianglestrip, -1);
    draw_vertex_texture(0, 0, 0, 0);
    draw_vertex_texture(_w, 0, 1, 0);
    draw_vertex_texture(0, _h, 0, 1);
    draw_vertex_texture(_w, _h, 1, 1);
    draw_primitive_end();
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

/// The pretend camera
function MpActorFeed() : MpFeed(spr_mp_thumb) constructor
{
    face = new MpDragonFace();
    length = 24;

    /// What the actor does at that second
    static play = function(_t)
    {
        static _part = function(_t, _from, _to) { return clamp(min(_t - _from, _to - _t) / 0.22, 0, 1); };
        static _soft = function(_v) { return _v * _v * (3 - 2 * _v); };
        var _f = face;
        _t = _t mod length;
        var _blink = max(_part(_t, 0.9, 1.15), _part(_t, 7.6, 7.85), _part(_t, 19.5, 19.75)) > 0 ? 1 : 0;
        _f.smile = _soft(max(_part(_t, 1.4, 4.2), _part(_t, 10.2, 13.4), _part(_t, 20.4, 23.4)));
        _f.shut_left = max(_blink, _soft(_part(_t, 10.8, 11.5)));
        _f.shut_right = max(_blink, _soft(_part(_t, 12.1, 12.8)));
        _f.brows = _soft(max(_part(_t, 8, 9.8), _part(_t, 14.2, 18.4), _part(_t, 21, 22)));
        _f.open = _soft(max(_part(_t, 8.2, 9.6) * 0.45, _part(_t, 14.6, 18.2)));
        _f.kiss = 0;
        _f.yaw = 24 * _soft(_part(_t, 4.4, 5.8)) - 24 * _soft(_part(_t, 6, 7.4)) + 14 * dsin((_t - 14.8) * 130) * _part(_t, 14.9, 18);
        _f.roll = 13 * _soft(_part(_t, 2.4, 3.9)) - 12 * _soft(_part(_t, 20.8, 22.6)) + 1.5 * dsin(_t * 60);
        _f.pitch = 2 * dsin(_t * 75) + 8 * dsin((_t - 18.6) * 360) * _part(_t, 18.6, 20.1);
    };
    static paint = function()
    {
        play(time);
        mp_dragon_draw(0, width, height, time, 3.0, face, 0, 0);
    };
}

function MpPageDragon() : MpPage(MediaPipeTask.FaceLandmarker, "face_landmarker.task", __mp_face_options(), spr_mp_thumb) constructor
{
    feed = new MpActorFeed();
    fullscreen = true;
    found = new MpDragonFace();     // what MediaPipe says
    face = new MpDragonFace();      // the dragon, a little behind
    seen = false;
    points = [];
    shape_names = [];
    clock = 0;
    fire = 0;
    canvas = -1;
    wide = 0;
    film = global.mp_show;
    frame = 0;
    asked = -1;                     // the film: the result that it waits for
    picture_ready = false;
    notes = "";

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
        var _both = min(_l, _r);
        _l = clamp((_l - _both * 0.6) * 3 - 0.15, 0, 1);
        _r = clamp((_r - _both * 0.6) * 3 - 0.15, 0, 1);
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

    static update = function()
    {
        var _dt = min(delta_time / 1000000, 0.1);
        if (film)
        {
            // one picture at a time: show it to MediaPipe, wait for what it finds, draw the dragon
            if (status_text != "" || picture_ready) return;
            if (asked < 0)
            {
                feed.time = frame / 30;
                feed.moving = false;
                feed.update();
                asked = results;
                mediapipe_submit_surface(task, feed.surface);
                return;
            }
            if (results == asked) return;
            asked = -1;
            picture_ready = true;
            follow(1 / 30);
            return;
        }
        feed.update();
        follow(_dt);
        if (task <= 0) return;
        if (feed.camera > 0)
        {
            if (mediapipe_task_is_ready(task) && mediapipe_task_get_camera(task) != feed.camera) mediapipe_task_set_camera(task, feed.camera);
        }
        else if (surface_exists(feed.surface)) mediapipe_submit_surface(task, feed.surface);
        if (global.mp_autotest && floor(clock * 4) != floor((clock - _dt) * 4) && seen)
        {
            var _w = feed.face, _f = found;
            mp_log($"info act {feed.time}: open {_w.open} {_f.open} gap {gap}, smile {_w.smile} {_f.smile}, brows {_w.brows} {_f.brows}, shut {_w.shut_left} {_f.shut_left} / {_w.shut_right} {_f.shut_right}, yaw {_w.yaw} {_f.yaw}, pitch {_w.pitch} {_f.pitch}, roll {_w.roll} {_f.roll}, fire {fire} {face.open} raw {shape("eyeBlinkLeft")} {shape("eyeBlinkRight")}");
        }
    };
    static follow = function(_dt)
    {
        clock += _dt;
        var _k = 1 - exp(-_dt * 22), _names = ["open", "smile", "kiss", "brows", "shut_left", "shut_right", "yaw", "pitch", "roll"];
        for (var _i = 0; _i < 9; _i++) face[$ _names[_i]] = lerp(face[$ _names[_i]], seen ? found[$ _names[_i]] : 0, _k);
        fire = clamp(fire + (face.open > 0.72 ? 2.6 : -3.2) * _dt, 0, 1);
    };
    static autotest_ready = function() { return seen && feed.time > feed.length * 0.72; };

    static picture = function(_pixels)
    {
        if (surface_exists(canvas) && surface_get_width(canvas) != _pixels) surface_free(canvas);
        var _h = round(_pixels * 9 / 16);
        if (!surface_exists(canvas)) canvas = surface_create(_pixels, _h);
        surface_set_target(canvas);
        mp_dragon_draw(1, _pixels, _h, clock, 2.25, face, fire, max(face.open, face.brows * 0.6));
        surface_reset_target();
        return canvas;
    };

    static draw = function()
    {
        if (film && !picture_ready) return;
        var _gw = display_get_gui_width(), _gh = display_get_gui_height();
        if (wide == 0) wide = film ? 1280 : mp_best_width([360, 480, 640, 800, 960, 1280], method(self, function(_p) { return picture(_p); }));
        picture(wide);
        gpu_set_tex_filter(true);
        draw_surface_stretched(canvas, 0, 0, _gw, _gh);
        // what the camera sees, and what MediaPipe finds in it
        var _w = 348, _h = _w * feed.height / max(feed.width, 1), _x = 22, _y = _gh - _h - 22;
        draw_set_colour(make_colour_rgb(236, 232, 222));
        draw_roundrect_ext(_x - 8, _y - 8, _x + _w + 8, _y + _h + 8, 14, 14, false);
        draw_set_colour(c_white);
        if (surface_exists(feed.surface)) draw_surface_stretched(feed.surface, _x, _y, _w, _h);
        gpu_set_tex_filter(false);
        if (seen)
        {
            draw_set_colour(make_colour_rgb(90, 255, 200));
            var _s = MEDIAPIPE_LANDMARK_SIZE, _n = array_length(points);
            draw_set_alpha(0.75);
            for (var _i = 0; _i < _n; _i += _s) draw_rectangle(_x + points[_i] * _w - 0.5, _y + points[_i + 1] * _h - 0.5, _x + points[_i] * _w + 0.5, _y + points[_i + 1] * _h + 0.5, false);
            draw_set_alpha(1);
            mediapipe_draw_landmarks(points, mediapipe_face_lines(), _x, _y, _w, _h, make_colour_rgb(90, 255, 200), 0);
        }
        // the values
        var _list = [["mouth", found.open], ["smile", found.smile], ["brows", found.brows], ["left eye", found.shut_left], ["right eye", found.shut_right]];
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            var _bx = _x + _w + 26, _by = _y + 14 + _i * 48, _v = seen ? _list[_i][1] : 0;
            mp_text(_bx, _by, _list[_i][0]);
            draw_set_colour(make_colour_rgb(30, 28, 44));
            draw_rectangle(_bx, _by + 22, _bx + 130, _by + 29, false);
            draw_set_colour(merge_colour(make_colour_rgb(90, 255, 200), make_colour_rgb(255, 130, 40), _v));
            draw_rectangle(_bx, _by + 22, _bx + 130 * _v, _by + 29, false);
        }
        draw_set_colour(c_white);
        if (film)
        {
            screen_save("show/" + string_replace_all(string_format(frame, 4, 0), " ", "0") + ".png");
            picture_ready = false;
            if (++frame >= feed.length * 30) game_end();
            return;
        }
        if (status_text != "") mp_text(40, 60, status_text, c_yellow);
        if (feed.camera_error != "") mp_text(40, 84, "Camera: " + feed.camera_error, c_yellow);
        if (feed.has_camera_extension() && mp_button(_gw - 230, _gh - 60, 200, 40, feed.camera > 0 ? "Use the actor" : "Use the camera")) toggle_camera();
    };
    static on_free = function() { if (surface_exists(canvas)) surface_free(canvas); };
}
