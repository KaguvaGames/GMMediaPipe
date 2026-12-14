// GMMediaPipe demo: three small games, one per kind of input. With a camera (GMCamera) you play; without one a made-up
// player (scr_mp_synth) does, while the model still analyses the photo behind the scenes.

function mp_big_text(_x, _y, _str, _scale, _col = c_white)
{
    draw_set_halign(fa_center);
    draw_set_valign(fa_middle);
    draw_set_colour(c_black);
    draw_text_transformed(_x + 2, _y + 2, _str, _scale, _scale, 0);
    draw_set_colour(_col);
    draw_text_transformed(_x, _y, _str, _scale, _scale, 0);
    draw_set_halign(fa_left);
    draw_set_valign(fa_top);
    draw_set_colour(c_white);
}

/// A panel of the game, 800 x 600 at 40, 70 as the pictures of the other pages
function mp_panel(_colour)
{
    draw_set_colour(_colour);
    draw_rectangle(40, 70, 840, 670, false);
    draw_set_colour(c_white);
}

// ---------------------------------------------------------------------------------------------------------------------
// Copy the face: the cartoon does what you do; do what the word says
// ---------------------------------------------------------------------------------------------------------------------
function MpPageFaceGame() : MpPage(MediaPipeTask.FaceLandmarker, "face_landmarker.task", __mp_face_options(), spr_mp_thumb) constructor
{
    words = ["SMILE", "OPEN YOUR MOUTH", "BLINK LEFT", "BLINK RIGHT", "CLOSE YOUR EYES", "RAISE YOUR EYEBROWS", "KISS", "LEAN LEFT", "LEAN RIGHT", "NOD: YES", "SHAKE: NO"];
    actions = new MediaPipeFaceActions();
    actions.calibrate();
    made_up = new MpFace();
    wanted = 0;
    won = 0;                // the one just done
    wanted_from = current_time;
    points_won = 0;
    flash = 0;
    with_camera = false;

    static on_result = function(_info)
    {
        if (feed.camera > 0) actions.update(_info);
    }

    static on_update = function()
    {
        if (with_camera != (feed.camera > 0))
        {
            with_camera = !with_camera;
            actions.calibrate();
        }
        if (!with_camera) pretend();
        actions.step();
        flash = max(0, flash - delta_time / 600000);
        if (!actions.calibrating && current_time - wanted_from > 500 && actions.pressed(wanted))
        {
            points_won++;
            flash = 1;
            won = wanted;
            wanted = (wanted + 1 + (points_won * 4) mod 5) mod MediaPipeFaceAction.Count;
            wanted_from = current_time;
        }
    }

    /// The made-up player does the wanted action, after a moment
    static pretend = function()
    {
        var _f = new MpFace(), _t = (current_time - wanted_from) / 1000 - 0.7;
        if (!actions.calibrating && _t > 0)
        {
            var _k = clamp(_t * 4, 0, 1);
            switch (wanted)
            {
                case MediaPipeFaceAction.Smile: _f.smile = 0.9 * _k; break;
                case MediaPipeFaceAction.MouthOpen: _f.jaw = 0.7 * _k; break;
                case MediaPipeFaceAction.BlinkLeft: _f.blink_l = 0.8 * _k; break;
                case MediaPipeFaceAction.BlinkRight: _f.blink_r = 0.8 * _k; break;
                case MediaPipeFaceAction.EyesClosed: _f.blink_l = 0.8 * _k; _f.blink_r = _f.blink_l; break;
                case MediaPipeFaceAction.BrowsUp: _f.brows = 0.85 * _k; break;
                case MediaPipeFaceAction.Kiss: _f.pucker = 0.97 * _k; break;
                case MediaPipeFaceAction.TiltLeft: _f.roll = 24 * _k; break;
                case MediaPipeFaceAction.TiltRight: _f.roll = -24 * _k; break;
                case MediaPipeFaceAction.Nod: _f.pitch = -14 * abs(dsin(_t * 270)); break;
                case MediaPipeFaceAction.Shake: _f.yaw = 18 * dsin(_t * 540); break;
            }
        }
        actions.add(_f.shapes(), _f.landmarks(), MP_SYNTH_ASPECT, current_time);
    }

    static autotest_ready = function() { return points_won >= 4; }

    /// A place on the cartoon: x to the right, y down, in head radiuses, leaning and turning with the head
    static at = function(_x, _y)
    {
        // the cartoon is a mirror: the player's left is on the left
        var _r = -actions.roll, _u = _x - actions.yaw * 0.012, _v = _y - actions.pitch * 0.014;
        return [440 + 190 * (_u * dcos(_r) - _v * dsin(_r)), 400 + 190 * (_u * dsin(_r) + _v * dcos(_r))];
    }

    static line = function(_list, _width, _colour)
    {
        draw_set_colour(_colour);
        for (var _i = 0; _i < array_length(_list); _i++)
        {
            draw_circle(_list[_i][0], _list[_i][1], _width / 2, false);
            if (_i > 0) draw_line_width(_list[_i - 1][0], _list[_i - 1][1], _list[_i][0], _list[_i][1], _width);
        }
    }

    static draw = function()
    {
        mp_panel(merge_colour(make_colour_rgb(46, 60, 110), make_colour_rgb(60, 160, 90), flash));
        draw_set_colour(make_colour_rgb(255, 205, 70));
        draw_circle(440, 400, 190, false);
        for (var _side = -1; _side <= 1; _side += 2)
        {
            var _blink = clamp(actions.amount(_side < 0 ? MediaPipeFaceAction.BlinkLeft : MediaPipeFaceAction.BlinkRight), 0, 1);
            var _e = at(_side * 0.38, -0.18);
            draw_set_colour(c_white);
            if (_blink < 0.5)
            {
                draw_ellipse(_e[0] - 34, _e[1] - 40 * (1 - _blink), _e[0] + 34, _e[1] + 40 * (1 - _blink), false);
                draw_set_colour(c_black);
                draw_circle(_e[0], _e[1], 15, false);
            }
            else line([at(_side * 0.38 - 0.17, -0.16), at(_side * 0.38, -0.1), at(_side * 0.38 + 0.17, -0.16)], 8, c_black);
            var _up = 0.2 * actions.amount(MediaPipeFaceAction.BrowsUp);
            line([at(_side * 0.2, -0.48 - _up), at(_side * 0.4, -0.55 - _up), at(_side * 0.6, -0.48 - _up)], 12, make_colour_rgb(120, 70, 20));
        }
        var _open = 0.22 * actions.amount(MediaPipeFaceAction.MouthOpen), _smile = 0.2 * actions.amount(MediaPipeFaceAction.Smile);
        var _w = 0.4 - 0.28 * clamp(actions.amount(MediaPipeFaceAction.Kiss), 0, 1), _upper = [], _lower = [];
        for (var _i = -3; _i <= 3; _i++)
        {
            var _c = 1 - sqr(_i / 3);
            array_push(_upper, at(_i / 3 * _w, 0.42 + _smile * (_c - 0.5) - _open * _c * 0.5));
            array_push(_lower, at(_i / 3 * _w, 0.42 + _smile * (_c - 0.5) + _open * _c));
        }
        if (_open > 0.03)
        {
            draw_primitive_begin(pr_trianglestrip);
            for (var _i = 0; _i < 7; _i++)
            {
                draw_vertex_colour(_upper[_i][0], _upper[_i][1], make_colour_rgb(110, 20, 30), 1);
                draw_vertex_colour(_lower[_i][0], _lower[_i][1], make_colour_rgb(110, 20, 30), 1);
            }
            draw_primitive_end();
        }
        line(_upper, 10, make_colour_rgb(190, 50, 50));
        line(_lower, 10, make_colour_rgb(190, 50, 50));

        mp_big_text(440, 110, actions.calibrating ? "Look ahead, calm face..." : words[flash > 0 ? won : wanted], 2.4, flash > 0 ? c_lime : c_white);
        mp_big_text(440, 160, !actions.tracking ? "No face in the picture" : (flash > 0 ? "Yes!" : ""), 1.5, c_yellow);
        mp_big_text(440, 640, string(points_won) + " done", 1.8);
        // what each action measures; the mark is where it starts to count
        for (var _i = 0; _i < MediaPipeFaceAction.Count; _i++)
        {
            var _y = 80 + _i * 30, _on = actions.held(_i);
            draw_set_colour(make_colour_rgb(44, 48, 58));
            draw_rectangle(880, _y, 1080, _y + 20, false);
            draw_set_colour(_on ? c_lime : make_colour_rgb(60, 120, 200));
            draw_rectangle(880, _y, 880 + 200 * (_i < array_length(actions.settings) ? clamp(actions.amount(_i), 0, 1) : _on), _y + 20, false);
            draw_set_colour(c_white);
            if (_i < array_length(actions.settings)) draw_line(880 + 200 * actions.settings[_i].press_at, _y, 880 + 200 * actions.settings[_i].press_at, _y + 20);
            mp_text(1090, _y + 2, string_lower(words[_i]), _on ? c_lime : c_ltgray);
        }
        if (feed.camera > 0) draw_surface_stretched(feed.surface, 880, 420, 200, 200 * feed.height / max(1, feed.width));
        else mp_text(880, 425, "A made-up player plays until\nyou turn the camera on");
        if (mp_button(1090, 480, 150, 34, "Calibrate")) actions.calibrate();
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Look and pop: look at a bubble for a moment. The whole window is the playing field
// ---------------------------------------------------------------------------------------------------------------------
function MpPageGazeGame() : MpPage(MediaPipeTask.FaceLandmarker, "face_landmarker.task", __mp_default_options(), spr_mp_thumb) constructor
{
    fullscreen = true;
    gaze = new MediaPipeGaze();
    made_up = new MpFace();
    bubble = 1;             // of 6: 3 x 2
    looked = array_create(6, 0);
    popped = 0;
    with_camera = false;
    tried = false;
    glance_from = current_time;

    static on_result = function(_info)
    {
        if (feed.camera > 0) gaze.update(_info);
    }

    static start = function(_count)
    {
        gaze.calibrate(_count);
        tried = true;
    }

    static on_update = function()
    {
        if (with_camera != (feed.camera > 0))
        {
            with_camera = !with_camera;
            gaze = new MediaPipeGaze();
            tried = false;
        }
        if (!with_camera)
        {
            if (!tried)
            {
                gaze.settle_ms = 250;       // a made-up player needs no time
                gaze.sample_ms = 250;
                start(9);
            }
            if (gaze.calibrating) made_up.look_at_screen(gaze.target_x, gaze.target_y);
            else if (current_time - glance_from > 400) made_up.look_at_screen((bubble mod 3 + 0.5) / 3, bubble < 3 ? 0.3 : 0.72);
            gaze.add(made_up.landmarks(), MP_SYNTH_ASPECT, current_time);
        }
        if (!gaze.calibrated) return;
        // the whole third of the window counts, not only the bubble: the gaze is coarse
        var _at = clamp(floor(gaze.x * 3), 0, 2) + (gaze.y > 0.51 ? 3 : 0);
        for (var _i = 0; _i < 6; _i++) looked[_i] = clamp(looked[_i] + (_i == _at && gaze.tracking ? 1 : -2) * delta_time / 1000000, 0, 1);
        if (looked[bubble] < 1) return;
        popped++;
        looked[bubble] = 0;
        bubble = (bubble + 1 + (popped * 3) mod 5) mod 6;
        glance_from = current_time;
    }

    static autotest_ready = function() { return popped >= 3; }

    static draw = function()
    {
        var _w = display_get_gui_width(), _h = display_get_gui_height();
        draw_clear(make_colour_rgb(20, 30, 48));
        if (gaze.calibrating)
        {
            mp_big_text(_w / 2, _h * 0.4, gaze.checking ? "A few more, to measure how well it works" : "Look at the dot, keep your head still", 1.6, c_ltgray);
            if (!gaze.tracking) mp_big_text(_w / 2, _h * 0.6, "No face in the picture", 1.6, c_yellow);
            mediapipe_draw_gaze_calibration(gaze, 0, 0, _w, _h);
            return;
        }
        for (var _i = 0; _i < 6; _i++)
        {
            var _x = (_i mod 3 + 0.5) / 3 * _w, _y = (_i < 3 ? 0.3 : 0.72) * _h, _mine = _i == bubble && gaze.calibrated;
            draw_set_colour(_mine ? make_colour_rgb(255, 120, 160) : make_colour_rgb(50, 74, 110));
            draw_circle(_x, _y, 100 + 26 * looked[_i] + (_mine ? 5 * dsin(current_time * 0.3) : 0), false);
            draw_set_colour(_mine ? make_colour_rgb(255, 200, 215) : make_colour_rgb(80, 108, 150));
            draw_circle(_x - 34, _y - 38, 18, false);
        }
        if (gaze.calibrated)
        {
            // a soft spot as big as the error, not a sharp pointer
            draw_set_alpha(0.35);
            draw_set_colour(gaze.blinking ? c_gray : c_yellow);
            draw_ellipse(gaze.x * _w - max(24, gaze.error_x * _w), gaze.y * _h - max(24, gaze.error_y * _h), gaze.x * _w + max(24, gaze.error_x * _w), gaze.y * _h + max(24, gaze.error_y * _h), false);
            draw_set_alpha(1);
        }
        mp_text(240, 20, with_camera ? "" : "A made-up player plays until you turn the camera on", c_ltgray);
        mp_text(40, 688, "Popped: " + string(popped) + (gaze.calibrated && with_camera ? "    Mean error of the calibration: " + string(round(gaze.error_x * 100)) + "% of the width, " + string(round(gaze.error_y * 100)) + "% of the height" : ""));
        if (tried && !gaze.calibrated) mp_big_text(_w / 2, _h / 2, "Your eyes were not seen to follow the dots. More light on your face, and nearer?", 1.3, c_yellow);
        if (gaze.head_moved) mp_big_text(_w / 2, _h / 2, "Your head moved: calibrate again", 1.6, c_yellow);
        if (mp_button(880, 682, 150, 30, "Calibrate, 9 dots")) start(9);
        if (mp_button(1040, 682, 110, 30, "5 dots")) start(5);
        if (feed.has_camera_extension() && mp_button(1160, 682, 110, 30, with_camera ? "Photo" : "Camera")) toggle_camera();
        if (status_text != "") mp_text(40, 44, status_text, c_yellow);
        if (feed.camera_error != "") mp_text(40, 60, "Camera: " + feed.camera_error, c_yellow);
    }
}

// ---------------------------------------------------------------------------------------------------------------------
// Forest walk: march on the spot to walk, jump over logs, duck under branches
// ---------------------------------------------------------------------------------------------------------------------
function MpPageWalkGame() : MpPage(MediaPipeTask.PoseLandmarker, "pose_landmarker_lite.task", __mp_default_options(), spr_mp_yoga) constructor
{
    body = new MediaPipeWalker();
    made_up = new MpBody();
    figure = undefined;     // landmarks to draw
    with_camera = false;
    metres = 0;
    glide = 0;              // the speed, smoothed
    air = 0;
    fall = 0;
    next_at = 9;            // the next obstacle, in metres
    next_low = true;        // a log to jump over; otherwise a branch to duck under
    cleared = 0;
    bumped = 0;
    trick_from = -10000;

    static on_result = function(_info)
    {
        if (feed.camera <= 0) return;
        body.update(_info);
        figure = _info.item_count > 0 ? points_of(_info, 0) : undefined;
    }

    static on_update = function()
    {
        if (with_camera != (feed.camera > 0))
        {
            with_camera = !with_camera;
            body = new MediaPipeWalker();
        }
        if (!with_camera) pretend();
        body.step();
        var _dt = min(0.05, delta_time / 1000000);
        bumped = max(0, bumped - _dt);
        glide += (body.pace * (bumped > 0 ? 1.5 : 5) - glide) * min(1, _dt * 5);
        // in the air the walk goes on, though the legs don't step
        metres += max(glide, air > 0 ? 3 : 0) * _dt;
        if (body.pressed(MediaPipeBodyAction.Jump) && air <= 0) fall = 4.4;
        air = max(0, air + fall * _dt);
        fall = air > 0 ? fall - 9 * _dt : 0;
        if (metres < next_at) return;
        // a hit only makes the walker stumble
        if (next_low ? air > 0.25 : body.held(MediaPipeBodyAction.Crouch)) cleared++;
        else bumped = 1;
        next_at += 9;
        next_low = !next_low;
    }

    static pretend = function()
    {
        made_up = new MpBody();
        var _ahead = next_at - metres, _t = (current_time - trick_from) / 1000;
        if (body.calibrated)
        {
            if (_t > 1.6 && _ahead < 1.7 && _ahead > 0) trick_from = current_time;
            if (_t > 1.6) made_up.march(current_time / 1000, 2.6);
            else if (next_low && _t < 0.45) made_up.rise = 0.45 * dsin(_t / 0.45 * 180);
            else if (!next_low && _t < 1.4)
            {
                made_up.march(current_time / 1000, 2.6);
                made_up.drop = 0.5 * clamp(_t * 5, 0, 1);
            }
            else made_up.march(current_time / 1000, 2.6);
        }
        figure = made_up.landmarks();
        body.add(figure, MP_SYNTH_ASPECT, current_time);
    }

    static autotest_ready = function() { return cleared >= 2; }

    static draw = function()
    {
        draw_rectangle_colour(40, 70, 840, 560, make_colour_rgb(120, 190, 240), make_colour_rgb(120, 190, 240), make_colour_rgb(215, 240, 250), make_colour_rgb(215, 240, 250), false);
        // trees, two rows
        for (var _row = 0; _row < 2; _row++)
        {
            var _gap = 170 - 30 * _row, _shift = (metres * (_row == 0 ? 30 : 60)) mod _gap;
            for (var _i = 0; _i < 8; _i++)
            {
                var _x = 40 + _i * _gap - _shift;
                if (_x < 90 || _x > 790) continue;
                draw_set_colour(make_colour_rgb(110, 78, 50));
                draw_rectangle(_x - 8, 430, _x + 8, 560, false);
                draw_set_colour(_row == 0 ? make_colour_rgb(120, 180, 130) : make_colour_rgb(60, 140, 80));
                draw_triangle(_x - 50, 470, _x + 50, 470, _x, 300 + 50 * _row, false);
            }
        }
        draw_set_colour(make_colour_rgb(86, 150, 70));
        draw_rectangle(40, 560, 840, 670, false);
        // the obstacle
        var _ox = 240 + (next_at - metres) * 100;
        if (_ox > 80 && _ox < 800)
        {
            draw_set_colour(make_colour_rgb(120, 70, 30));
            if (next_low) draw_roundrect_ext(_ox - 22, 520, _ox + 22, 564, 20, 20, false);
            else
            {
                draw_rectangle(_ox - 10, 72, _ox + 10, 420, false);
                draw_set_colour(make_colour_rgb(50, 120, 60));
                draw_ellipse(_ox - 60, 390, _ox + 60, 452, false);
            }
        }
        // the walker
        var _low = body.held(MediaPipeBodyAction.Crouch) ? 45 : 0, _foot = 562 - air * 110, _swing = dsin(metres * 200) * 26 * min(1, glide);
        draw_set_colour(bumped > 0 ? c_red : make_colour_rgb(40, 60, 140));
        draw_line_width(240, _foot - 60 + _low * 0.5, 240 + _swing, _foot, 10);
        draw_line_width(240, _foot - 60 + _low * 0.5, 240 - _swing, _foot, 10);
        draw_line_width(240, _foot - 60 + _low * 0.5, 240, _foot - 115 + _low, 16);
        draw_set_colour(make_colour_rgb(255, 215, 170));
        draw_circle(240, _foot - 138 + _low, 22, false);

        mp_big_text(440, 110, body.calibrating ? "Stand still for a second..." : (!body.tracking ? "Step back: shoulders to knees in the picture" : (bumped > 0 ? "Oops!" : (next_at - metres < 4 ? (next_low ? "JUMP" : "DUCK") : "March on the spot"))), 2);
        mp_big_text(440, 640, string(floor(metres)) + " m    " + string(cleared) + " cleared    " + string(body.steps) + " steps", 1.5);
        mp_text(880, 80, "Speed: " + string_format(body.cadence, 1, 1) + " steps per second");
        draw_set_colour(make_colour_rgb(30, 33, 40));
        draw_rectangle(880, 110, 1240, 380, false);
        if (with_camera && surface_exists(feed.surface)) draw_surface_stretched(feed.surface, 880, 110, 360, 270);
        if (figure != undefined) mediapipe_draw_landmarks(figure, mediapipe_pose_lines(), 880, 110, 360, 270, body.tracking ? c_lime : c_orange, 3);
        if (!with_camera) mp_text(880, 388, "A made-up player plays until\nyou turn the camera on");
        if (mp_button(880, 430, 150, 34, "Calibrate")) body.calibrate();
    }
}
