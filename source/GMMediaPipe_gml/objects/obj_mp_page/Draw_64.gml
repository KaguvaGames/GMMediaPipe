draw_clear(make_colour_rgb(24, 26, 32));
mp_text(40, 20, global.mp_pages[global.mp_page].title);
page.draw();
if (!page.fullscreen) page.draw_status(880, 600);
if (!page.fullscreen && page.feed.camera <= 0 && mp_button(880, 650, 150, 34, page.feed.moving ? "Stop the photo" : "Move the photo")) page.feed.moving = !page.feed.moving;
if (page.fullscreen && !global.mp_show) mp_text(40, 20, global.mp_pages[global.mp_page].title);
else if (page.feed.has_camera_extension())
{
    if (mp_button(1045, 650, 150, 34, page.feed.camera > 0 ? "Use the photo" : "Use the camera")) page.toggle_camera();
}
else mp_text(1045, 650, "For a live camera, add\nthe GMCamera extension", c_gray);

// 25 results, and the next page 2 seconds later: in a browser the test program takes the screenshot from outside
if (auto_done && current_time > auto_next)
{
    auto_next = infinity;
    mp_autotest_next();
    exit;
}
if (global.mp_autotest && !auto_done && ((page.results >= 25 && page.autotest_ready()) || current_time > auto_limit))
{
    auto_done = true;
    var _skip = os_type == os_android && string_pos("needs OpenGL ES 3.1", page.status_text) > 0;
    if (_skip) mp_log("SKIP page " + string(global.mp_page + 1) + ": " + page.status_text);
    else mp_check("page " + string(global.mp_page + 1) + " " + global.mp_pages[global.mp_page].title, page.results >= 25 && page.autotest_ready() && page.status_text == "", string(page.results) + " results. " + page.status_text);
    var _st = mediapipe_task_get_stats(page.task);
    mp_log("info " + string(_st.average_ms) + " ms per frame, " + string(page.results) + " results in " + string(frames) + " frames, " + string(fps) + " fps");
    mp_screenshot("page" + string(global.mp_page + 1));
    auto_next = current_time + (os_browser == browser_not_a_browser ? 0 : 2000);
}
