mp_text(40, 30, "GMMediaPipe demo");
mp_text(40, 54, "GMMediaPipe " + mediapipe_get_version() + ", Google MediaPipe Tasks " + mediapipe_get_library_version(), c_ltgray);
if (mediapipe_get_availability() != MediaPipeStatus.Ok) mp_text(40, 78, mediapipe_last_error(), c_yellow);
for (var _i = 0; _i < array_length(global.mp_pages); _i++)
{
    var _p = global.mp_pages[_i];
    if (mp_button(40, 110 + _i * 62, 280, 48, _p.title))
    {
        global.mp_page = _i;
        room_goto(rm_mp_page);
    }
    mp_text(350, 126 + _i * 62, _p.info, c_ltgray);
}
if (mp_button(40, 110 + array_length(global.mp_pages) * 62, 280, 48, "Self-test")) room_goto(rm_mp_tests);
mp_text(350, 126 + array_length(global.mp_pages) * 62, "Checks everything with the photos of the project, no camera needed", c_ltgray);
mp_text(40, 680, "Everything runs on this device: no picture is sent anywhere. Photo credits: docs/CREDITS.md", c_gray);
