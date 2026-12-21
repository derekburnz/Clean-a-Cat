---
name: pad-room
description: Settings in the notch with a gamepad at notchdev (issue 3679, padRoom, PR 3680): cause, fix, method
---
- Issue 3679 (launch-blocker for live push 3254): full check red at notchdev only, scene PadMenuWindow, Settings card 796 px in the 750 px layer, 23 px into the 47 px notch strip.
- Cause: Window.wide on a non-touch input (gamepad) returns width * BIG_PC (1.2); callers cap at screen width less SCREEN_MARGIN, and the screen includes the notch strips. Touch path uses the layer room less BIG_SIDE, so touch was fine. Settings short width 900 -> 1080 -> 1061 cap.
- Fix: switch padRoom (client, UI/Window Window.wide): gamepad width capped at max(width, room/scale - BIG_SIDE). Settings now 702 px like touch.
- Method: repro in 35 s with `node uigate.mjs --sizes notchdev --scene PadMenuWindow --out /tmp/x`; scenes/*.json give each piece's x,y,w,h to compare with a touch scene (MenuFrameSettings). 13 scenes at all 18 gated sizes with --jobs 4 took 6.5 min on a cloud thread.
