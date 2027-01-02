// What the pages with the drawn player share: the pretend camera, the picture over the whole window, light that shines, sparks, and the film
// of a page (picture by picture, each one is 1/60 s whatever the computer needs for it).

/// The whole target, in strips, so that no single one keeps the graphics card busy for too long
function mp_cover(_w, _h, _texture = -1, _strips = 1)
{
    for (var _i = 0; _i < _strips; _i++)
    {
        var _a = _i / _strips, _b = (_i + 1) / _strips;
        draw_primitive_begin_texture(pr_trianglestrip, _texture);
        draw_vertex_texture(0, _h * _a, 0, _a);
        draw_vertex_texture(_w, _h * _a, 1, _a);
        draw_vertex_texture(0, _h * _b, 0, _b);
        draw_vertex_texture(_w, _h * _b, 1, _b);
        draw_primitive_end();
        if (_strips > 1) draw_flush();
    }
}
function mp_uniform(_shader, _name, _a, _b = 0, _c = 0, _d = 0) { shader_set_uniform_f(shader_get_uniform(_shader, _name), _a, _b, _c, _d); }
/// A surface of this size: the one that is there, or a new one
function mp_surface(_surface, _w, _h)
{
    if (surface_exists(_surface) && (surface_get_width(_surface) != _w || surface_get_height(_surface) != _h)) surface_free(_surface);
    return surface_exists(_surface) ? _surface : surface_create(_w, _h);
}

/// The picture of the drawn player on the surface that is the target now. _view: { zoom, eye, aim, place, bright, ground }
function mp_player_draw(_player, _w, _h, _time, _view)
{
    var _s = mp_player_solve(_player), _sh = shd_mp_player;
    shader_set(_sh);
    mp_uniform(_sh, "u_view", _w / _h, _time, _view.zoom, _view.place);
    mp_uniform(_sh, "u_eye", _view.eye[0], _view.eye[1], _view.eye[2], _view.bright);
    mp_uniform(_sh, "u_aim", _view.aim[0], _view.aim[1], _view.aim[2], _view.ground);
    mp_uniform(_sh, "u_talk", _player.open, _player.shut_right, _player.brows, _player.shut_left);
    mp_uniform(_sh, "u_more", _player.smile, _player.kiss, _player.gaze[0], _player.gaze[1]);
    mp_uniform(_sh, "u_head", degtorad(_player.yaw), degtorad(_player.pitch), degtorad(_player.roll));
    shader_set_uniform_f_array(shader_get_uniform(_sh, "u_body"), _s.body);
    shader_set_uniform_f_array(shader_get_uniform(_sh, "u_hand"), _s.hands);
    shader_set_uniform_f_array(shader_get_uniform(_sh, "u_ways"), _s.ways);
    gpu_set_blendenable(false);
    mp_cover(_w, _h, -1, _w > 1000 ? 8 : 1);
    gpu_set_blendenable(true);
    shader_reset();
}

/// The pretend camera: the drawn player does what _act says at each second, again and again
function MpPlayerFeed(_act, _length) : MpFeed(spr_mp_thumb) constructor
{
    act = _act;
    length = _length;
    view = { zoom: 2.6, eye: [0, -0.5, 8], aim: [0, -0.95, 0], place: 0, bright: 1, ground: 0 };
    player = mp_player();
    static paint = function()
    {
        player = mp_player();
        act(player, time mod length);
        mp_player_draw(player, width, height, time, view);
    };
}

/// A page with the drawn player, or you. The page's own: simulate(seconds), compose(width, height) draws on the surface that it gets
function MpShowPage(_type, _model, _options, _act, _length) : MpPage(_type, _model, _options, spr_mp_thumb) constructor
{
    feed = new MpPlayerFeed(_act, _length);
    feed.paint_w = 640;
    feed.paint_h = 360;
    fullscreen = true;
    canvas = -1;
    picture = -1;
    light = -1;
    soft_a = -1;
    soft_b = -1;
    clock = 0;
    wide = 0;
    hint = "";
    sparks = [];
    film = global.mp_show;
    frame = 0;
    asked = -1;
    picture_ready = false;
    if (film)
    {
        feed.paint_w = global.mp_film.feed;
        feed.paint_h = round(global.mp_film.feed * 9 / 16);
    }

    static simulate = function(_dt) {};
    static compose = function(_w, _h) { draw_surface_stretched(picture, 0, 0, _w, _h); };
    static on_close = function() {};
    static on_free = function()
    {
        on_close();
        var _all = [canvas, picture, light, soft_a, soft_b];
        for (var _i = 0; _i < 5; _i++) if (surface_exists(_all[_i])) surface_free(_all[_i]);
    };

    static update = function()
    {
        if (!film)
        {
            var _dt = min(delta_time / 1000000, 0.05);
            feed.update();
            clock += _dt;
            simulate(_dt);
            if (task <= 0) return;
            if (feed.camera > 0)
            {
                if (mediapipe_task_is_ready(task) && mediapipe_task_get_camera(task) != feed.camera) mediapipe_task_set_camera(task, feed.camera);
            }
            else if (surface_exists(feed.surface)) mediapipe_submit_surface(task, feed.surface);
            return;
        }
        // the film, one picture at a time: show it to MediaPipe, wait for what it finds, draw the game
        if (status_text != "" || picture_ready) return;
        var _f = global.mp_film;
        if (asked < 0)
        {
            feed.time = _f.from + frame / _f.rate;
            feed.moving = false;
            feed.update();
            asked = results;
            mediapipe_submit_surface(task, feed.surface, 1000 + floor(frame * 1000 / _f.rate));
            return;
        }
        if (results == asked) return;
        asked = -1;
        picture_ready = true;
        clock += 1 / _f.rate;
        simulate(1 / _f.rate);
    };

    /// Where a landmark is on the screen: [x across the height, y], 0..1 from the top. The picture fills the window, a part of it may be cut off
    static spot = function(_points, _n)
    {
        var _i = _n * MEDIAPIPE_LANDMARK_SIZE, _a = 16 / 9, _f = feed.width / max(feed.height, 1), _x = _points[_i], _y = _points[_i + 1];
        if (_f < _a) _y = (_y - 0.5) * _a / _f + 0.5;
        else _x = (_x - 0.5) * _f / _a + 0.5;
        return [_x * _a, _y];
    };

    static spark = function(_x, _y, _vx, _vy, _life, _size, _colour, _fall = 0.8)
    {
        if (array_length(sparks) < 700) array_push(sparks, { px: _x, py: _y, vx: _vx, vy: _vy, life: _life, long: _life, size: _size, colour: _colour, fall: _fall });
    };
    static move_sparks = function(_dt)
    {
        for (var _i = array_length(sparks) - 1; _i >= 0; _i--)
        {
            var _s = sparks[_i];
            _s.life -= _dt;
            if (_s.life <= 0) { sparks[_i] = sparks[array_length(sparks) - 1]; array_pop(sparks); continue; }
            var _k = exp(-_dt * 1.6);
            _s.vx *= _k;
            _s.vy = _s.vy * _k + _s.fall * _dt;
            _s.px += _s.vx * _dt;
            _s.py += _s.vy * _dt;
        }
    };
    static draw_sparks = function(_h)
    {
        for (var _i = 0; _i < array_length(sparks); _i++)
        {
            var _s = sparks[_i], _k = _s.life / _s.long, _w = max(_s.size * _h * (0.35 + 0.65 * _k), 1);
            draw_set_alpha(min(_k * 2, 1));
            mp_line(_s.px * _h, _s.py * _h, (_s.px - _s.vx * 0.03) * _h, (_s.py - _s.vy * 0.03) * _h, _w, _s.colour);
        }
        draw_set_alpha(1);
    };

    /// Everything that glows is drawn between light_begin() and light_end(), which puts it on the target with its shine
    static light_begin = function(_w, _h)
    {
        light = mp_surface(light, _w, _h);
        surface_set_target(light);
        draw_clear_alpha(c_black, 1);
        gpu_set_blendmode(bm_add);
    };
    static light_end = function(_w, _h, _shine = 1)
    {
        gpu_set_blendmode(bm_normal);
        surface_reset_target();
        var _sw = ceil(_w / 4), _sh = ceil(_h / 4);
        soft_a = mp_surface(soft_a, _sw, _sh);
        soft_b = mp_surface(soft_b, _sw, _sh);
        gpu_set_tex_filter(true);
        gpu_set_blendenable(false);
        for (var _i = 0; _i < 2; _i++)
        {
            shader_set(shd_mp_blur);
            mp_uniform(shd_mp_blur, "u_step", (1 + _i * 1.7) / _sw, 0, 1);
            surface_set_target(soft_b);
            mp_cover(_sw, _sh, surface_get_texture(_i == 0 ? light : soft_a));
            surface_reset_target();
            mp_uniform(shd_mp_blur, "u_step", 0, (1 + _i * 1.7) / _sh, 1);
            surface_set_target(soft_a);
            mp_cover(_sw, _sh, surface_get_texture(soft_b));
            surface_reset_target();
            shader_reset();
        }
        gpu_set_blendenable(true);
        glow = _shine;
    };
    static light_put = function(_w, _h)
    {
        gpu_set_blendmode(bm_add);
        draw_surface(light, 0, 0);
        var _c = make_colour_rgb(255 * min(glow, 1), 255 * min(glow, 1), 255 * min(glow, 1));
        draw_surface_stretched_ext(soft_a, 0, 0, _w, _h, _c, 1);
        if (glow > 1) draw_surface_stretched_ext(soft_a, 0, 0, _w, _h, c_white, glow - 1);
        gpu_set_blendmode(bm_normal);
    };
    glow = 1;

    /// Draws what glows, when a page has something: between light_begin and light_end
    static lights = function(_w, _h) {};

    static make_picture = function(_w, _h)
    {
        gpu_set_tex_filter(true);
        picture = mp_surface(picture, _w, _h);
        surface_set_target(picture);
        draw_clear(c_black);
        if (surface_exists(feed.surface))
        {
            var _s = max(_w / feed.width, _h / feed.height);
            draw_surface_stretched(feed.surface, (_w - feed.width * _s) / 2, (_h - feed.height * _s) / 2, feed.width * _s, feed.height * _s);
        }
        surface_reset_target();
        light_begin(_w, _h);
        lights(_w, _h);
        light_end(_w, _h);
        gpu_set_tex_filter(true);
        before(_w, _h);
        canvas = mp_surface(canvas, _w, _h);
        surface_set_target(canvas);
        draw_clear(c_black);
        compose(_w, _h);
        light_put(_w, _h);
        surface_reset_target();
        gpu_set_tex_filter(false);
    };
    /// What needs surfaces of its own
    static before = function(_w, _h) {};

    static draw = function()
    {
        var _gw = display_get_gui_width(), _gh = display_get_gui_height();
        if (film)
        {
            if (!picture_ready) return;
            var _f = global.mp_film;
            picture_ready = false;
            if (mp_film_wants(_f.from + frame / _f.rate))
            {
                make_picture(_f.wide, round(_f.wide * 9 / 16));
                // drawn larger than it is saved: smooth edges
                var _small = surface_create(1920, 1080);
                surface_set_target(_small);
                gpu_set_blendenable(false);
                gpu_set_tex_filter(true);
                draw_surface_stretched(canvas, 0, 0, 1920, 1080);
                gpu_set_tex_filter(false);
                gpu_set_blendenable(true);
                surface_reset_target();
                surface_save(_small, _f.folder + "/" + string_replace_all(string_format(frame, 4, 0), " ", "0") + ".png");
                surface_free(_small);
                draw_surface_stretched(canvas, 0, 0, _gw, _gh);
            }
            if (++frame >= _f.long * _f.rate) game_end();
            return;
        }
        if (wide == 0) wide = 1280;
        make_picture(wide, round(wide * 9 / 16));
        gpu_set_tex_filter(true);
        draw_surface_stretched(canvas, 0, 0, _gw, _gh);
        gpu_set_tex_filter(false);
        overlay(_gw, _gh);
        if (status_text != "") mp_text(40, 60, status_text, c_yellow);
        if (feed.camera_error != "") mp_text(40, 84, "Camera: " + feed.camera_error, c_yellow);
        mp_text(40, _gh - 40, hint);
        if (feed.has_camera_extension() && mp_button(_gw - 230, _gh - 60, 200, 40, feed.camera > 0 ? "Use the drawn player" : "Use the camera")) toggle_camera();
    };
    static overlay = function(_w, _h) {};

    /// The player's part of a divided window, on its left: [left, top, width, height] of the camera's picture. The side leans, from _top to _end
    static panel = function(_w, _h, _top = 0.70, _end = 0.61)
    {
        var _m = (_top + _end) / 2, _s = max(_h * (_top + 0.01) / feed.width, _h / feed.height), _pw = feed.width * _s, _ph = feed.height * _s;
        return [(_h * _m - _pw) / 2, (_h - _ph) / 2, _pw, _ph];
    };
    static panel_draw = function(_w, _h, _top = 0.70, _end = 0.61)
    {
        if (!surface_exists(feed.surface)) return;
        var _p = panel(_w, _h, _top, _end), _a = _h * _top, _b = _h * _end, _v0 = -_p[1] / _p[3], _v1 = (_h - _p[1]) / _p[3];
        draw_primitive_begin_texture(pr_trianglestrip, surface_get_texture(feed.surface));
        draw_vertex_texture(0, 0, -_p[0] / _p[2], _v0);
        draw_vertex_texture(_a, 0, (_a - _p[0]) / _p[2], _v0);
        draw_vertex_texture(0, _h, -_p[0] / _p[2], _v1);
        draw_vertex_texture(_b, _h, (_b - _p[0]) / _p[2], _v1);
        draw_primitive_end();
    };
    static panel_edge = function(_h, _colour, _top = 0.70, _end = 0.61)
    {
        var _d = (_top - _end) * 20 / _h;
        mp_line(_h * (_top + _d), -20, _h * (_end - _d), _h + 20, _h * 0.012, _colour);
    };
}

/// GMMEDIAPIPE_SHOW = the page to film (its name in global.mp_pages: fire, fruit...), _FROM = the first second, _LONG = how many, _RATE = pictures a
/// second, _WIDE = the width, _FEED = the width of the camera's picture, _STILLS = only these seconds ("1.5,4"), for a quick look
function mp_film_init()
{
    var _get = function(_name, _else) { var _v = environment_get_variable("GMMEDIAPIPE_" + _name); return _v == "" ? _else : _v; };
    var _what = _get("SHOW", "");
    global.mp_show = os_browser == browser_not_a_browser && _what != "";
    global.mp_film = { page: _what, from: real(_get("FROM", "0")), long: real(_get("LONG", "10")), rate: real(_get("RATE", "60")), wide: real(_get("WIDE", "1920")),
        feed: real(_get("FEED", "2880")), stills: _get("STILLS", "") == "" ? [] : string_split(_get("STILLS", ""), ","), folder: "gmmediapipe_show_" + _what };
    if (!global.mp_show) return;
    if (directory_exists(global.mp_film.folder)) directory_destroy(global.mp_film.folder);
    directory_create(global.mp_film.folder);
    for (var _i = 0; _i < array_length(global.mp_pages); _i++) if (global.mp_pages[_i][$ "key"] == _what) global.mp_page = _i;
}
function mp_film_wants(_t)
{
    var _s = global.mp_film.stills;
    if (array_length(_s) == 0) return true;
    for (var _i = 0; _i < array_length(_s); _i++) if (abs(_t - real(_s[_i])) < 0.5 / global.mp_film.rate) return true;
    return false;
}

/// A line with round, soft ends, for the light surface
function mp_line(_x1, _y1, _x2, _y2, _width, _colour)
{
    var _a = point_direction(_x1, _y1, _x2, _y2), _nx = lengthdir_x(_width / 2, _a + 90), _ny = lengthdir_y(_width / 2, _a + 90), _ex = lengthdir_x(_width / 2, _a), _ey = lengthdir_y(_width / 2, _a), _al = draw_get_alpha();
    draw_primitive_begin(pr_trianglefan);
    draw_vertex_colour((_x1 + _x2) / 2, (_y1 + _y2) / 2, _colour, _al);
    draw_vertex_colour(_x1 - _ex, _y1 - _ey, _colour, 0);
    draw_vertex_colour(_x1 + _nx, _y1 + _ny, _colour, _al * 0.6);
    draw_vertex_colour(_x2 + _nx, _y2 + _ny, _colour, _al * 0.6);
    draw_vertex_colour(_x2 + _ex, _y2 + _ey, _colour, 0);
    draw_vertex_colour(_x2 - _nx, _y2 - _ny, _colour, _al * 0.6);
    draw_vertex_colour(_x1 - _nx, _y1 - _ny, _colour, _al * 0.6);
    draw_vertex_colour(_x1 - _ex, _y1 - _ey, _colour, 0);
    draw_primitive_end();
}
/// A round light
function mp_dot(_x, _y, _width, _colour)
{
    var _r = _width * 0.6;
    draw_primitive_begin(pr_trianglefan);
    draw_vertex_colour(_x, _y, _colour, draw_get_alpha());
    for (var _i = 0; _i <= 20; _i++) draw_vertex_colour(_x + lengthdir_x(_r, _i * 18), _y + lengthdir_y(_r, _i * 18), _colour, 0);
    draw_primitive_end();
}
/// Lightning from one point to another. The same _seed gives the same way
function mp_zap(_x1, _y1, _x2, _y2, _seed, _wild, _width, _colour)
{
    var _n = 9, _px = _x1, _py = _y1, _d = point_distance(_x1, _y1, _x2, _y2), _a = point_direction(_x1, _y1, _x2, _y2) + 90;
    for (var _i = 1; _i <= _n; _i++)
    {
        var _k = _i / _n, _r = frac(abs(sin(_seed * 12.9898 + _i * 78.233)) * 43758.5453) - 0.5;
        var _o = _r * _wild * _d * (_i == _n ? 0 : 1), _qx = lerp(_x1, _x2, _k) + lengthdir_x(_o, _a), _qy = lerp(_y1, _y2, _k) + lengthdir_y(_o, _a);
        mp_line(_px, _py, _qx, _qy, _width, _colour);
        _px = _qx;
        _py = _qy;
    }
}

/// What a page needs to know of a hand: the points on the screen, the middle of the palm, how big it is, how far the fingers are open (0..1)
function mp_hand_found(_page, _info, _item)
{
    var _p = _page.points_of(_info, _item), _spots = [];
    for (var _i = 0; _i < 21; _i++) array_push(_spots, _page.spot(_p, _i));
    var _mx = 0, _my = 0, _mid = [0, 5, 9, 13, 17];
    for (var _i = 0; _i < 5; _i++) { _mx += _spots[_mid[_i]][0] / 5; _my += _spots[_mid[_i]][1] / 5; }
    var _far = function(_s, _a, _b) { return point_distance(_s[_a][0], _s[_a][1], _s[_b][0], _s[_b][1]); };
    var _size = max(_far(_spots, 0, 9), _far(_spots, 5, 17) * 1.2, 0.01), _open = 0;
    for (var _i = 0; _i < 4; _i++) _open += clamp((_far(_spots, 8 + _i * 4, 0) / max(_far(_spots, 5 + _i * 4, 0), 0.01) - 1.1) / 0.6, 0, 1) / 4;
    var _side = mediapipe_result_get_category(_info.result, MediaPipeCategoryKind.Handedness, _item, 0).category_name;
    return { points: _spots, mx: _mx, my: _my, size: _size, open: _open, side: _side };
}
