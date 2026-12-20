# page-video: the game page video cut

Two ways to cut. The skill `page-video` says how a round with the owner runs; this page is the tool reference.

| Tool | Use it for |
|---|---|
| `gameplay-take.md`, `finish_gameplay.sh`, `check_take.sh` | **The store page video now** (issue 3567): a plain gameplay preview Roblox accepts. Take plan, the upload encode (1080p, about 15 Mbps, the game's music), and the check before Derek uploads |
| `build.sh` + `finish.sh` | The store page video as cut in rounds r3 to r14 (issue 1798): speed ramps per shot, exact frame counts, a song written to the picture, sound effects on frames, the title letter drop, a copy with scene numbers |
| `cut.sh` | A plain join of takes with one music file (carried over from a first game; not run end to end since) |

## The r14 pipeline
Needs `ffmpeg`, Python with `numpy`, `scipy`, `Pillow`. Runs in a cloud thread; the PC is only needed to record.

```
P=library/areas/motion-fx/video-tools/page-video; W=/tmp/pv
bash $P/build.sh $P/r14/shots.txt <takes root> $W                  # picture: $W/video.mp4, frames.txt
python3 $P/measure.py $W/video.mp4                                 # cuts, flashes, small changes, by frame
python3 $P/measure.py $W/video.mp4 sheet 44 78 2 /tmp/sheet.jpg    # numbered frames, to find an action by eye
AXES=700,100 python3 $P/titleanim.py <Fredoka .ttf> $W/title 207 1.0 "<TITLE>"
bash $P/finish.sh $W $P/r14/sync.txt $P/r14/sfx.txt $W/title <out base>   # <out base>.mp4 and -numbered.mp4
python3 $P/check_sync.py <out base>.mp4 $P/r14/sync.txt             # hits on their frames, loudness, peak
```

`r14/` is the cut the owner approved on 2026-12-16 (26.9 s): `shots.txt`, `sync.txt`, `sfx.txt`. Run as above with the takes root set to the shared folder's `work/1798-page-video/`, it gives back the sent file bit for bit (picture and sound). Start a new cut by copying that folder.

| File | What it does |
|---|---|
| `build.sh` | Shot table (scene, take, start, end, speed, hold) to an exact-frame 1080p 30 fps picture |
| `measure.py` | Prints the frames where something changes; draws a numbered frame sheet |
| `titleanim.py` | The title letter drop as PNG frames, letter holes filled |
| `song_sync.py` | The song, its tempo set from two measured frames so both hits land on the picture |
| `sfx.py` | The game's own sounds placed on frames from an events file, with levels against the music |
| `mix.py` | Song + effects, a limiter that does not shift time |
| `finish.sh` | Runs the three above, lays the title on the last scene, muxes, draws scene numbers |
| `check_sync.py` | Reads the finished mp4: where the hits really start, loudness, true peak |

## Measure
Sound is placed on picture frames (seconds = frame / 30), always measured on the built picture, never worked out from the shot table alone.
- Flash: the first brighter frame (`measure.py` prints it). The hit goes on that frame, not the brightest one.
- Title: the last letter lands `START + 0.08 x (letters - 1) + 0.133` seconds into the outro; round up to a frame. That frame is `hit` in the sync file. In r13 the hit sat a third of a second after the landing and the owner asked for it to be lined up.
- An action with no cut (crate set down, cat steps out, shake, bow lands): draw a sheet and read the frame.

## Rules for the page video
The store page upload follows `gameplay-take.md`: HUD on, avatar in view, 1x, no added text, real 1920x1080 source. Roblox refused the r14 trailer below (2026-12-17) and a soft 1x recut (2026-12-19). The r14 rules stay for social videos:
- Real gameplay only. No mouse pointer, no Robux price or sale badge.
- No on-screen text except the title drop on the outro (social videos only).
- Smooth takes with no repeated frames. Speed-ups are fine in social videos; no jump cut inside a shot the owner wants as one shot.
- Music and effects: only the game's own synth and sound files (original, safe off Roblox). No voice.
- Scripts take paths, text and frames as arguments. Videos never go in git: drafts and takes live in the shared folder `work/<issue>-<name>/`.

## cut.sh
`./cut.sh RAW_DIR shots.txt [music file]` joins raw takes into one 1920x1080, 30 fps clip. Shot list format in `shots.example.txt`. `OUT=path/to/file.mp4` sets the output. Runs in Git Bash on Windows.
