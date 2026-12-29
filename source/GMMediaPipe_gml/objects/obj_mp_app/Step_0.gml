if (global.mp_autotest && room == rm_mp_menu) room_goto(rm_mp_tests);
if (!global.mp_autotest && room != rm_mp_menu && (keyboard_check_pressed(vk_escape) || keyboard_check_pressed(vk_backspace))) room_goto(rm_mp_menu);
if (!started && !global.mp_autotest && room == rm_mp_menu) room_goto(rm_mp_page);    // the demo starts with its first page
started = true;
