---
name: page-video
description: "Use when cutting or re-cutting the store page video or another gameplay video for Derek: review rounds with numbered drafts, speed-ramp cuts, music lined up to the picture, gentle sound effects, checks before sending. Not for recording takes in Studio (video-tools/recording-tips.md) or animated story videos (growth story-kit)."
---

# Page video

**Store page video: read `library/areas/motion-fx/video-tools/page-video/gameplay-take.md` first (issue 3567).** Roblox refused the r14 trailer and a soft 1x recut (2026-12-17 and 2026-12-19): the store page takes only a plain gameplay preview, HUD on, avatar in view, 1x, no title or added text, a real 1920x1080 source at about 15 Mbps, 30 to 45 s. The trailer rules below (speed-ups, no HUD, the title drop, scene numbers in the upload) are kept for social videos and for numbered review drafts only; never for the store page upload.

How the store page video was made over rounds r3 to r14 (issue 1798, approved 2026-12-16: "very well done and with sound fx"). Tools and the command list: `library/areas/motion-fx/video-tools/page-video/README.md`. The approved cut is `r14/` there. Cutting runs in a cloud thread with ffmpeg; only recording needs the PC.

## How a round with Derek runs
1. He watches a draft and sends notes, often several messages. Wait for the whole list when he says more is coming.
2. Write every note as a numbered line in `work/<issue>-<name>/reshoot-list-N.md` in the shared folder, in his words, and sort each into: edit fix (this thread), reshoot (a PC take thread, through the coordinator), game fix (an issue, through the coordinator). Tick each line when done. A round that skipped lines got "a lot of what I said didnt get done".
3. Fix only what the notes say. Never restage, reorder or re-time a scene he did not mention ("stop changing so much just do fixes", 2026-12-13). A note that needs a new take is a reshoot, not an edit trick.
4. Send two files: clean, and numbered (a scene number top left), so his next notes can say "scene 3". Number scenes the way he talks about them (he counts the bow with the camera).
5. Reply in a few bullets, each one sentence or less: what changed, by scene. Say what could not be checked by ear.

## What he wants in the picture
- Fast, straight into the action: door opens, cut to the counter. Trim dead time before and after each action. Speed-ups are fine for social videos, never for the store page (gameplay-take.md); jump cuts inside a scene are not, no zoom crops.
- The dirty to clean wash is the hook: the cat must look clearly dirty and get fully clean (no missed patch), then shake.
- The game's own camera and angles. One front angle for scrub, shake, bow and photo. The photo camera appears on the left as in game.
- The same cat through the wash scenes; one customer in the intro; no repeated customer looks.
- No mouse pointer, prices or stray pop-up text. The store page video keeps the HUD on (gameplay-take.md); social videos may hide it. Check every frame of a take for a stray label and cut those frames out.
- The outro: pull out from the tree, title letters drop one by one, closed letter parts filled. He called it perfect: leave it in social videos; the store page upload has no title (Roblox: no promotional text).

## The cut
- A shot table per round (`shots.txt`): scene, take, start, end, speed, hold. `build.sh` cuts each shot to an exact frame count at 30 fps and prints the frame range of every shot. Keep one table per round and a `<draft>-shots.md` beside the draft saying what changed and why.
- "Speed up everything 1.2x except A and B" means multiply the old speeds by 1.2 for the others and leave A and B byte for byte the same.
- Takes: uploads from the PC to the shared folder fail. Read them from the PC's Downloads video folder with the device folder tools and copy them in. Outside takes need a save with the Gold Spa Sign built, or the wall over the door is bare.
- Look at a contact sheet of the finished file before sending, every time.

## Music lined up to the picture
Derek's ask: the music must hit on the camera flash and on the title landing. Do not nudge the picture to fit a beat; write the song to the picture.
1. Measure two frames on the built picture: the first brighter frame of the flash, and the frame the last title letter lands on (`measure.py`, and the title timing in the README).
2. Put a whole number of bars between them and take the tempo from that: `bar = (hit - flash) / 30 / bars`, pick the count that lands between 110 and 130 BPM. r14: 7 bars, 122.93 BPM.
3. The flash is the downbeat of a bar after a V chord and a one beat stop; the title is the downbeat after a riser and roll bar. Start the song with a pickup so bar lines fall where step 2 puts them.
4. Things off the grid (each look change, each letter landing) get a bell placed by frame, not by beat.
5. Keep the pulse simple and steady. Cuts that miss a beat by a few frames are fine; a tempo that changes per scene is not.
- Sources: only the game's synth (`assets/clean-a-cat/audio/synth/music.py`). Outside music sites are blocked from cloud threads, and Creator Store music may not leave Roblox. He asked for the game's Christmas or spa feel, not the Warm Bubbles spa loop.
- Each instrument group is levelled as a whole stem: a long loud riser in a shared stem pushes everything else in it down. Give it its own stem.

## Sound effects
- Use the sound the game plays for that moment (`docs/audio/clean-a-cat/sound-list.md`), from `assets/clean-a-cat/audio/{sfx,ui}`, on the frame the action shows. Tonal ones must fit the song's key (the song is in C; the chimes in C and G fit, the reveal chime with its G sharp does not).
- Gentle: the effects track about 9 LU under the music. Short pops about 8 to 12 dB under the music around them, a continuous bed (sponge) about 10 dB under, low rumbles (purr) need more level to be heard at all, the shutter on the flash at full file level because the hit covers it.
- Match the game's own habits: the crate thud at pitch 1.25, pops a little higher on each repeat.
- `sfx.py` prints each effect's level against the music at that moment: read it before mixing.

## Before sending
- Store page upload: `check_take.sh` on the file must print PASS (1920x1080, under 60 s, under 100 MB, about 15 Mbps, AAC 48 kHz), and every take behind it must pass `check_take.sh --take` (a real 1920x1080 source).
- `check_sync.py` on the finished mp4: both hits within 5 ms of their frames, about -16 LUFS, true peak under -1 dBFS.
- A contact sheet of the numbered file; the frames around the flash and the title landing.
- A cloud thread cannot listen. Say so in the reply and ask him to say if an effect is too loud or too quiet.
- Files go in the shared folder under `work/<issue>-<name>/current/`, never loose at the top level and never in git.
