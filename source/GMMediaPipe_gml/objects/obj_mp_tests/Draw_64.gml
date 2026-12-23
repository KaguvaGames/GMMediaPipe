draw_clear(make_colour_rgb(24, 26, 32));
mp_text(40, 20, "Self-test: " + (finished ? "finished, " : "running, step " + string(checks.step) + ", ") + string(global.mp_passed) + " passed, " + string(global.mp_failed) + " failed",
        global.mp_failed > 0 ? c_red : (finished ? c_lime : c_white));
var _n = array_length(global.mp_log_lines), _first = max(0, _n - 96);
for (var _i = _first; _i < _n; _i++)
{
    var _k = _i - _first, _l = global.mp_log_lines[_i];
    mp_text(20 + (_k div 32) * 420, 60 + (_k mod 32) * 20, string_copy(_l, 1, 50), string_pos("FAIL", _l) == 1 ? c_red : c_ltgray);
}
if (checks.live_camera.prompt != "")
{
    draw_set_colour(c_black);
    draw_set_alpha(0.8);
    draw_rectangle(0, 300, display_get_gui_width(), 420, false);
    draw_set_alpha(1);
    mp_big_text(display_get_gui_width() / 2, 360, checks.live_camera.prompt, 2, c_yellow);
}
