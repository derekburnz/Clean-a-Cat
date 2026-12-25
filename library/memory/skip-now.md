---
name: skip-now
description: Nothing loads after Skip on the loading screen (issue 4178, skipNow, PR 4238): causes, fix, traps
---
- Derek 2026-12-23 8:59 PM ET: "MAIN ISSUE IF NOT FIXED - IF SKIPPING loading screen at start nothing loads even if a player skips the ui especially and spa part of the game should pretty much instantly load"; 9:00 PM: "post that to live when done asap". From his phone, dev or live not said.
- Skip itself has no side effect (it only removes the screen; nothing else starts when the screen ends). The screen was the cover for waits of our own:
  1. hudReady hides every HUD button until the HUD's pictures are in, up to HUD_HOLD 10 s from client start. After Skip: no buttons. Reproduced in the gate.
  2. UI/Preload's join batch (all icons, 48 portraits, then windowPreload's rest) uses ContentProvider:PreloadAsync, which goes ahead of the world's meshes and textures. Read from code, my inference that this draws the spa late on a phone; not timed on a device.
- Fix, off switch skipNow: Skip calls PictureReady.skip() (held() false at once, buttons show with hudReady's stand-ins; PictureReady.wait still waits for the real pictures). On every join the big preload waits for PreloadRules.worldHad: game loaded and download queue empty, WORLD_TURN 6 s after loaded at most, WORLD_CAP 15 s from client start.
- Gate numbers (phone 844 x 390, pictures late): switch off 0 of 6 menu buttons after Skip until pictures land or the 10 s cap; on 6 of 6 one frame after Skip. Spa time cannot be measured in the cloud.
- Not done: nothing shortens the save wait (ProfileStore session lock on a fast rejoin, 5 to 40 s); after a Skip in that case coins and unlocks still arrive with the save. If Derek still sees an empty game after Skip with skipNow on, read the JoinTimes output line (joinFast) for the save time first.
- Traps: the gate rig's game has no IsLoaded method and may lack RequestQueueSize (pcall both). Scene HudReadyLands writes IsLoaded true on every picture and leaves it, so a later scene that needs late pictures must write IsLoaded nil first (SkipNow.luau unland). uigate-pick's list changes with main, so a scene can pass in one prepush run and fail in the next; rerun the exact list from the log with `node uigate.mjs --sizes phone --scene a,b,c`.
- State 2026-12-23 10:53 PM ET: PR 4238 merged (af2dad89), Review-QA PASS; the live push thread was told to take it to live at once. Dev publish and live push not checked by this thread. Not yet seen on a device.
