# Face, eyes and legs as a controller

Three GML constructors in `GMMediaPipe_Tools` turn landmarks into game input. They add no native code and no model: the
face ones use `face_landmarker.task`, the walker uses `pose_landmarker_lite.task`.

| | Needs | Gives |
|---|---|---|
| `MediaPipeFaceActions` | FaceLandmarker with `blendshapes = true` | 11 buttons: smile, open mouth, left / right blink, eyes closed, raised eyebrows, kiss, tilt left / right, nod, shake |
| `MediaPipeGaze` | FaceLandmarker | where on the screen the player looks, 0..1, coarse |
| `MediaPipeWalker` | PoseLandmarker | steps, speed, jump, crouch |

All three work the same way: `update(info)` in the task's listener, with every result. Results arrive 10 to 30 times a second,
the game runs at 60, so call `step()` once per game step and then read `pressed()`, `held()` and `released()`. A press that comes
and goes between two game steps is still seen. `add(...)` takes plain numbers instead of a result, for tests and recordings.

## Face actions

```gml
// Create
var _o = new MediaPipeOptions();
_o.mode = MediaPipeMode.Live;
_o.blendshapes = true;
face = new MediaPipeFaceActions();
face.calibrate();                       // "look ahead, calm face" for 1.2 seconds
task = mediapipe_task_create(MediaPipeTask.FaceLandmarker, "mediapipe/face_landmarker.task", _o, function(_t)
{
    if (_t.success) mediapipe_task_set_listener(_t.task, function(_info) { face.update(_info); });
});

// Step
face.step();
if (face.pressed(MediaPipeFaceAction.BrowsUp)) jump();
if (face.held(MediaPipeFaceAction.MouthOpen)) eat(face.amount(MediaPipeFaceAction.MouthOpen));
steer = face.roll / 20;                 // also: face.yaw, face.pitch, in degrees
```

- **Left and right are the player's own.** Give the task the camera's picture unmirrored (GMCamera's hand-off does that), or set
  `face.swap_sides = true`.
- **Calibration:** `calibrate()` learns the calm face (some people always pout a little). `calibrate_action(action)` then learns
  how strongly this player does one action; `calibration_ok` is false when nothing was seen.
- **Against false alarms:** each action has its own press and release level and has to last a moment
  (`face.settings[action]`: `press_at`, `release_at`, `hold_ms`). A blink counts only when one eye closes and the other doesn't; both
  eyes have to stay shut for 0.4 s. Eyes are ignored while the head is turned away or looks down.
- **Nod and shake** need three swings within 1.4 s, so one glance down or aside is nothing. They are pressed for a quarter of
  a second, about 0.5 to 1 s after the head starts to move: good for yes / no, too slow for reactions.
- Some people can't blink with one eye. Always offer another action for the same thing.

## Gaze

```gml
gaze = new MediaPipeGaze();             // listener: gaze.update(_info);
gaze.calibrate(9);                      // 5 to 9 dots, then 4 more that only measure the error

// Draw GUI
mediapipe_draw_gaze_calibration(gaze, 0, 0, display_get_gui_width(), display_get_gui_height());
if (gaze.calibrated) column = clamp(floor(gaze.x * 3), 0, 2);
```

**This is for a few big buttons, not a mouse pointer.** In a webcam picture an iris is only 5 to 15 pixels wide and moves by a few
pixels from one screen edge to the other.

- After a calibration `gaze.error_x` and `error_y` hold the **mean error measured on that player**, at four places the
  calibration did not learn from, as parts of the screen's width and height; `worst_x`, `worst_y` the largest. Make buttons at least
  twice as big as the error, let the player look for about a second before a button counts, and use fewer buttons when the error is big.
- `calibration_ok` is false when the eyes were not seen to follow the dots (dark room, reflecting glasses, too far away).
- It holds while the head stays about where it was. `gaze.head_moved` turns true when it is more than 4 cm aside or 15% nearer or
  farther: calibrate again.
- During a blink x and y stay where they were (`gaze.blinking`).

**Measured (2026-12-13), a best case:** the demo's self-test paints irises on a photo, shrinks it to what a webcam sees (640 x 480,
69 pixels between the outer corners of the eyes), shakes it a little and runs a 9-dot calibration and 20 new places through the real model.
Mean error **3% of the screen's width and 11% of its height**; 90% of the places were under 7% and 21%. The right one of 6 fields
(3 x 2) was found 15 times in 20, with places close to the borders included. The calibration's own estimate was the same 3% and 11%. A
real person will be worse: eyelids, light, glasses and a head that moves are not in this test, and **nobody has tried it with a real
camera yet**. Up and down is the weak direction: prefer columns to rows, 3 x 2 at most.

## Walking on the spot

```gml
body = new MediaPipeWalker();           // listener: body.update(_info);

// Step
body.step();
x += body.pace * 8;                     // 0..1; body.cadence = steps per second, body.steps = all steps
if (body.pressed(MediaPipeBodyAction.Jump)) vspeed = -10;
crouching = body.held(MediaPipeBodyAction.Crouch);
```

- The camera has to see the player **from the shoulders to the knees, from the front**. `body.tracking` is false otherwise: tell them
  to step back (about 2 to 3 m from a laptop).
- It calibrates itself while the player first stands still for a second (`body.calibrating`), and again on `calibrate()`.
- A step counts when the knees go up **in turn**: lifting one leg, also again and again, is none. The first two steps are therefore
  counted together, at the second one. The speed drops to 0 between 0.6 and 1.5 s after the last step, sooner after fast walking.
- A jump needs hips, shoulders and (if seen) both feet to rise fast; tiptoe and coming nearer don't count. A crouch needs hips and
  shoulders to go down together; bending forward doesn't count. Sitting down does.
- All levels are fields, in lengths of the player's trunk: `knee_press`, `jump_press`, `crouch_press` and their `_release`.
- Games that make people jump need a word about space around them.

## Tested how

With made-up players (`scr_mp_synth`: landmarks of a head and a body we move ourselves, with trembling) at 30, 20, 15 and 12
pictures per second: every action gives one press and one release and nothing else, and 17 kinds of harmless movement (natural blinks,
talking, looking around, a glance at the keyboard, standing on one leg, bending, swaying, coming nearer...) give none. Through
the real models, the demo's photos check the head angles, both tilts, a smile against no smile, irises painted on a
photo, and a body on one leg.

**Barely tested with a person:** on a Pixel 9 and an iPhone 13 (2026-12-22) the face actions ran on a real face for 25 s, without checking each action against what the person did; gaze and walking have not been tried by a person. The press levels are estimates from the models' range of values; expect to adjust some.
