// GMMediaPipe demo: the picture source (photos or a camera), GUI helpers, the log and the autotest switches.

#macro MP_MODELS "mediapipe/"

// ---------------------------------------------------------------------------------------------------------------------
// The picture the pages analyse
// ---------------------------------------------------------------------------------------------------------------------

/// A picture that moves: a photo that sways and zooms a little (so tracking has something to follow without a camera),
/// or a real camera when the GMCamera extension is in the project too. Photos are drawn into .surface (640 x 480).
function MpFeed(_sprite) constructor
{
    sprite = _sprite;
    surface = -1;
    paint_w = 640;          // the size of the picture without a camera
    paint_h = 480;
    width = 640;
    height = 480;
    moving = true;
    time = 0;
    camera = 0;
    cameras = [];           // { cam_id, label }, filled when a camera opens
    camera_error = "";
    camera_buffer = -1;

    // The demo also works without GMCamera: its functions are only called when this says it is there
    static has_camera_extension = function()
    {
        return asset_get_index("device_camera_open") != -1;
    }

    /// The cameras to choose from: the first one that faces the player, the first one on the back, then every other kind
    /// (USB cameras). A phone lists each back lens as a camera: one is enough here.
    static camera_list = function()
    {
        var _list = [], _all = device_camera_get_devices();
        for (var _f = 1; _f <= 2; _f++)         // DeviceCameraFacing.Front, .Back (the enum isn't there without GMCamera)
        {
            for (var _i = 0; _i < array_length(_all); _i++)
            {
                if (_all[_i].facing != _f) continue;
                array_push(_list, { cam_id: _all[_i].id, label: _f == 1 ? "Front camera" : "Back camera" });
                break;
            }
        }
        for (var _i = 0; _i < array_length(_all); _i++)
        {
            if (_all[_i].facing != 1 && _all[_i].facing != 2) array_push(_list, { cam_id: _all[_i].id, label: "Camera " + string(array_length(_list) + 1) });
        }
        return _list;
    }

    static camera_start = function()
    {
        if (!has_camera_extension() || camera > 0) return;
        camera_error = "";
        // the one chosen last, on any page: the first time, the one that faces the player
        cameras = camera_list();
        var _id = array_length(cameras) > 0 ? cameras[global.mp_camera_index mod array_length(cameras)].cam_id : "";
        var _r = device_camera_open(_id, undefined, method(self, function(_e) { if (_e.error != 0) camera_error = _e.message; }));
        if (_r > 0) camera = _r;
    }

    static camera_stop = function()
    {
        if (camera <= 0) return;
        device_camera_close(camera);
        camera = 0;
        width = paint_w;
        height = paint_h;
    }

    /// The next camera of the list (front, back, ...)
    static camera_next = function()
    {
        if (camera <= 0) return;
        // a browser tells the whole list only after the player has allowed the camera
        cameras = camera_list();
        if (array_length(cameras) < 2) return;
        global.mp_camera_index = (global.mp_camera_index + 1) mod array_length(cameras);
        camera_stop();
        camera_start();
    }

    static update = function()
    {
        if (camera > 0)
        {
            // the camera's own picture, upright and mirrored, only to show it: the analysis reads the camera natively
            var _w = device_camera_get_width(camera), _h = device_camera_get_height(camera);
            if (_w <= 0 || _h <= 0) return;
            if (camera_buffer == -1 || buffer_get_size(camera_buffer) < _w * _h * 4)
            {
                if (camera_buffer != -1) buffer_delete(camera_buffer);
                camera_buffer = buffer_create(_w * _h * 4, buffer_fixed, 1);
                buffer_fill(camera_buffer, 0, buffer_u8, 0, _w * _h * 4);
            }
            if (device_camera_read_rgba(camera, camera_buffer, 0, true) > 0)
            {
                __fit_surface(_w, _h);
                buffer_set_surface(camera_buffer, surface, 0);
            }
            return;
        }
        if (moving) time += delta_time / 1000000;
        __fit_surface(paint_w, paint_h);
        surface_set_target(surface);
        paint();
        surface_reset_target();
    }

    /// The picture without a camera, on the surface: the photo, which moves a little
    static paint = function()
    {
        draw_clear_alpha(make_colour_rgb(60, 64, 72), 1);
        var _s = min(width / sprite_get_width(sprite), height / sprite_get_height(sprite)) * (1 + 0.05 * sin(time * 0.9));
        var _a = 3 * sin(time * 0.7);
        var _px = width / 2 + 24 * sin(time * 1.1), _py = height / 2 + 12 * sin(time * 1.6);
        var _ox = sprite_get_width(sprite) / 2 * _s, _oy = sprite_get_height(sprite) / 2 * _s;
        gpu_set_tex_filter(true);
        draw_sprite_ext(sprite, 0, _px - lengthdir_x(_ox, _a) - lengthdir_x(_oy, _a - 90), _py - lengthdir_y(_ox, _a) - lengthdir_y(_oy, _a - 90), _s, _s, _a, c_white, 1);
        gpu_set_tex_filter(false);
    }

    static __fit_surface = function(_w, _h)
    {
        if (surface_exists(surface) && (surface_get_width(surface) != _w || surface_get_height(surface) != _h)) surface_free(surface);
        if (!surface_exists(surface)) surface = surface_create(_w, _h);
        width = _w;
        height = _h;
    }

    static free = function()
    {
        camera_stop();
        if (surface_exists(surface)) surface_free(surface);
        if (camera_buffer != -1) buffer_delete(camera_buffer);
        camera_buffer = -1;
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// GUI
// ---------------------------------------------------------------------------------------------------------------------

/// Draws text with a dark shadow
function mp_text(_x, _y, _str, _col = c_white)
{
    draw_set_colour(c_black);
    draw_text(_x + 1, _y + 1, _str);
    draw_set_colour(_col);
    draw_text(_x, _y, _str);
    draw_set_colour(c_white);
}

/// A button in GUI space; returns true when it is clicked this frame
function mp_button(_x, _y, _w, _h, _label, _selected = false)
{
    var _over = point_in_rectangle(device_mouse_x_to_gui(0), device_mouse_y_to_gui(0), _x, _y, _x + _w, _y + _h);
    draw_set_colour(_selected ? make_colour_rgb(60, 120, 200) : (_over ? make_colour_rgb(70, 76, 90) : make_colour_rgb(40, 44, 52)));
    draw_roundrect_ext(_x, _y, _x + _w, _y + _h, 10, 10, false);
    draw_set_colour(c_white);
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_text(_x + _w / 2, _y + _h / 2, _label);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    return _over && mouse_check_button_pressed(mb_left);
}

// ---------------------------------------------------------------------------------------------------------------------
// Autotest
// ---------------------------------------------------------------------------------------------------------------------

function mp_log(_str)
{
    show_debug_message("GMMEDIAPIPE " + _str);
    array_push(global.mp_log_lines, _str);
    var _f = file_text_open_write("gmmediapipe_autotest_log.txt");
    if (_f < 0) return;
    for (var _i = 0; _i < array_length(global.mp_log_lines); _i++)
    {
        file_text_write_string(_f, global.mp_log_lines[_i]);
        file_text_writeln(_f);
    }
    file_text_close(_f);
}

function mp_screenshot(_tag)
{
    // in a browser tools/web/mp_cdp.mjs takes the picture when it sees the line in the console
    if (os_browser == browser_not_a_browser) screen_save("gmmediapipe_autotest_" + _tag + ".png");
    mp_log("screenshot " + _tag);
}

/// Autotest: the self-test, then every page (each shows a result, takes a screenshot and calls this again), then ends
function mp_autotest_next()
{
    if (global.mp_live_only) global.mp_auto_index = array_length(global.mp_pages);
    global.mp_auto_index++;
    if (global.mp_auto_index < array_length(global.mp_pages))
    {
        global.mp_page = global.mp_auto_index;
        if (room == rm_mp_page) room_restart();
        else room_goto(rm_mp_page);
        return;
    }
    mp_log("done RESULT=" + (global.mp_failed == 0 ? "PASS" : "FAIL") + " passed=" + string(global.mp_passed) + " failed=" + string(global.mp_failed));
    if (os_browser == browser_not_a_browser) game_end();
}

function mp_check(_name, _cond, _detail = "")
{
    if (_cond)
    {
        global.mp_passed++;
        mp_log("PASS " + _name);
    }
    else
    {
        global.mp_failed++;
        mp_log("FAIL " + _name + (_detail != "" ? ": " + string(_detail) : ""));
    }
    return _cond;
}

function mp_check_eq(_name, _got, _want)
{
    return mp_check(_name, _got == _want, "got " + string(_got) + ", want " + string(_want));
}

function mp_check_near(_name, _got, _want, _tol)
{
    return mp_check(_name, is_numeric(_got) && abs(_got - _want) <= _tol, "got " + string(_got) + ", want " + string(_want));
}
