/// One page of the demo (scr_mp_pages). global.mp_page says which
page = global.mp_pages[global.mp_page].make();
frames = 0;
auto_done = false;
auto_next = infinity;
auto_limit = current_time + 300000;
