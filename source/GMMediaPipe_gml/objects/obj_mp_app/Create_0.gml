/// The demo's persistent object: the page header, Escape goes back to the menu, the autotest.
global.mp_log_lines = [];
global.mp_passed = 0;
global.mp_failed = 0;
global.mp_page = 0;
global.mp_camera_index = 0;   // which camera of MpFeed.camera_list() the pages open
global.mp_auto_index = -1;
global.mp_autotest = environment_get_variable("GMMEDIAPIPE_AUTOTEST") == "1";
for (var _i = 0; _i <= parameter_count(); _i++)
{
    if (string_pos("autotest", parameter_string(_i)) > 0) global.mp_autotest = true;
}
// live only: just the part with a person in front of the phone's camera (scr_mp_live_checks)
global.mp_live_only = environment_get_variable("GMMEDIAPIPE_LIVE") == "1";
for (var _i = 0; _i <= parameter_count(); _i++) if (parameter_string(_i) == "live") global.mp_live_only = true;
if (global.mp_live_only) global.mp_autotest = true;
mp_pages_init();
// GMMEDIAPIPE_SHOW=1: writes the film of "Be the dragon" to the folder show in the save folder
global.mp_show = os_browser == browser_not_a_browser && environment_get_variable("GMMEDIAPIPE_SHOW") == "1";
if (global.mp_show)
{
    if (directory_exists("show")) directory_destroy("show");
    directory_create("show");
}
started = false;
draw_set_circle_precision(64);
// an unhandled GML error goes to the autotest log too (the runner's message box is not seen in a test run)
exception_unhandled_handler(function(_e)
{
    mp_log("GML ERROR " + string(_e.longMessage));
    mp_log("stack " + string(_e.stacktrace));
    mp_log("done RESULT=FAIL");
    return 0;
});
mp_log("GMMediaPipe " + mediapipe_get_version() + ", MediaPipe " + mediapipe_get_library_version() + ", os_type " + string(os_type) + ", autotest " + string(global.mp_autotest));
