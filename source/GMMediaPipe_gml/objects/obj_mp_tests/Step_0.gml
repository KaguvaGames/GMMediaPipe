checks.update();
if (checks.done && !finished)
{
    finished = true;
    mp_log("checks: " + string(global.mp_passed) + " passed, " + string(global.mp_failed) + " failed");
    if (global.mp_autotest) mp_autotest_next();
}
