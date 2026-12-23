# Store page video: the gameplay take (issue 3567)

The steps for the next store page video. They replace the trailer style of r3 to r14 for the store page only.

## Why
Roblox refused two uploads with the same line, "does not meet the Video Quality Guidelines", and no reason:
- 2026-12-17, r14 (asset 126190660062176): a trailer. Speed ramps, hidden HUD, scripted camera, a title drop.
- 2026-12-19, r15-gameplay (asset 122615790074753): 1x and no title, but soft. Cut from 1504x812 Studio takes scaled up, under 1.3 Mbps, 720p.

Roblox staff on the DevForum ([thread](https://devforum.roblox.com/t/roblox-game-page-trailer-keeps-getting-rejected/4768090)): uploads must be gameplay preview videos, not trailers, and every video is reviewed by hand. Not allowed: cinematic trailers, dramatized gameplay or graphics beyond what players see, real-life footage, voiceover, narration, music with lyrics, content no longer in the game, promotional text.

## Roblox's limits (Videos page, 2026-12-19)
mp4 or mov, at most 100 MB, at most 60 s, 640x360 to 1920x1080, 16:9, 15 Mbps recommended, 3 uploads a month (refused ones count). At 15 Mbps a 60 s file is 112 MB, over the limit: cut to **30 to 45 s**.

## What the video shows
One player playing normally on a PC, as a new player sees it.
- **HUD on**: coins, buttons, the wash step list. The coin count is gameplay and is fine.
- **The player's own avatar in view**, the game's own camera. No Camera mode (cameraMode), no Freecam, no scripted orbit, push or close-up.
- **1x speed** all through. No speed ramps, holds, slow motion or zoom crops.
- **No added text**: no title, logo, arrows, captions or scene numbers. The game's own UI text is fine.
- **Sound**: the game's own music and sound files. No lyrics, no voice.
- **Only what is on live on upload day.** Anything that is only on in dev stays out, or the live push goes first.
- **Plain cuts only**, at most 4, each from one moment of play to a later one. No fades or wipes.
- Kids rules still hold: no window with a Robux price, sale card or Starter Pack offer open, no other player's name, no chat, no Studio UI, no mouse pointer or click rings.
- The first 2 s are what Home shows: open on the dirty cat, not an empty room.

## Content, about 40 s
1. The avatar at the counter with a clearly dirty pale cat waiting; take it (3 to 5 s).
2. Carry it to the tub and put it in (4 to 6 s).
3. Scrub with real strokes until fully clean, rinse, dry (15 to 20 s). Dirty to clean is the hook; no patch left.
4. Bow, photo (the camera appears on the left as in game), the recap with the coins earned, tap Next cat (8 to 10 s).
5. Optional: 3 to 5 s walking out past the spa sign into the town.
Record each part as its own continuous take with 2 s spare at each end. Record two of each; the cutter picks.

## Setup (Sync-Agent, PC)
- Newest main, a local scratch place (`library/areas/sync/studio-pc.md`), never the live place, never saved.
- Seeds: a pale cat with the level 4 filthy coat, Gold Spa Sign built, some coins. `_QATestName = "Tester Mia"` so the spa sign shows no real name.
- Switches as live has them (read `docs/growth/go-live/` and the live switch list in issue 3254); hints off (hintsToggle) so no tip card covers the cat. Turn Hints back on after the last take: the setting is saved, and with it off the bow marks are gone (issue 3904).
- Desktop view, no device simulator. Graphics quality at its top level.
- Close the Starter Pack offer and any pop-up before the take starts.
- Input: real mouse drags and keys, as in the wash loop playtests (`docs/playtests/2026-12-16-wash-loop-final.md`). Walking with qaWalk is fine. Never the Studio test step hook: it skips the scrub on screen.

## Capture at a real 1920x1080
The old takes were soft because Studio's play area on Derek's 1920x1080 screen is at most 1504x800. Scaling that up is what Roblox refused. Get a real 1920x1080 picture one of these ways, in this order, and check the first take with `check_take.sh <take> --take` before recording the rest.
1. **Studio window bigger than the screen.** Close Explorer, Properties and Output (View tab). Move and size the Studio window with SetWindowPos (PowerShell) until `workspace.CurrentCamera.ViewportSize` reads at least 1920x1080, 16:9. Window capture (gfxcapture by window handle) records the whole window even past the screen edge. Crop the viewport out of a test frame, then record. Not yet tried on this PC: if Windows will not let the window grow, go to 2.
2. **Roblox Player on the dev place**, fullscreen (F11) at 1920x1080, Graphics quality 10, the same gfxcapture of the Roblox window. Dev is not live. If Sync cannot drive the player app, ask the coordinator for Derek to play the 4 parts while Sync records; the coordinator passes it to him as one short line.
Encoder for the raw take: 30 fps, no cursor, `-c:v libx264 -preset veryfast -crf 14 -pix_fmt yuv420p` (or the GPU encoder at a similar quality), a fixed `-t`, never killed early. Name takes `gp_<part>_<n>.mp4` in `Downloads\roblox\video\<date>\`.

## Cut and finish (cloud thread)
```
P=library/areas/motion-fx/video-tools/page-video
for t in <takes>/*.mp4; do bash $P/check_take.sh "$t" --take; done       # every take real 1080p, not choppy
FIT="scale=1920:1080:flags=lanczos,setsar=1" bash $P/build.sh shots.txt <takes root> /tmp/gp   # every speed 1
bash $P/finish_gameplay.sh /tmp/gp assets/clean-a-cat/audio/music/CleanACat_Music_SpaA.ogg <out>.mp4 [sfx.txt]
bash $P/check_take.sh <out>.mp4 <sheet>.jpg                               # must print PASS
```
The upload encode is a constant 15 Mbps (`-minrate 15M -maxrate 15M -x264-params nal-hrd=cbr`, issue 3666): an average target undershot to 7.8 Mbps on still Studio takes. 45 s at 15 Mbps is about 86 MB, under the 100 MB limit. `finish.sh` does the same with `UPLOAD=1`.
Use the music the game plays in the spa at that time of year. Sound effects are optional; if used, the same rules as the skill (the game's own files, gentle).
Before sending: look at the sheet and every cut by eye for a pop-up, a price card or a name. The file goes in the shared folder `work/1798-page-video/current/`, never in git: from the PC, `bash library/_tools/pc-inbox.sh send <out>.mp4 <sheet>.jpg`, then a cloud thread runs `pc-inbox.sh get <name> work/1798-page-video/current/` for each (`library/_shared/media.md`). Derek watches it and uploads it himself.
