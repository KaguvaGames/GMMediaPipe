// Draw GUI End: after the page, which clears the whole screen in its Draw GUI
draw_set_halign(fa_left);
draw_set_valign(fa_top);
if (room != rm_mp_menu)
{
    if (mp_button(1080, 10, 170, 56, "Back to menu") && !global.mp_autotest) room_goto(rm_mp_menu);
    mp_text(790, 28, string(fps) + " fps", c_ltgray);
    if (room == rm_mp_page && instance_exists(obj_mp_page) && obj_mp_page.page.feed.camera > 0)
    {
        // shows the camera in use; a tap goes to the next one
        var _page = obj_mp_page.page, _list = _page.feed.cameras, _n = array_length(_list);
        var _label = _n > 0 ? _list[global.mp_camera_index mod _n].label : "Camera";
        if (mp_button(880, 10, 190, 56, _label + "\n(tap to switch)") && !global.mp_autotest) _page.next_camera();
    }
}
