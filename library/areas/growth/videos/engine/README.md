# The page engine for the simple, story and moving words videos

How the December 2026 social videos were made on a cloud thread, with no Studio and no PC. Each video is one web page scene. Every animation is a pure function of the time `t`, so a script can ask the page for any frame, film it frame by frame and lay the sound on after. Moved here from the shared folder on 2026-12-23 (issue 4116). The scripts are as they ran: terse, and with the paths of the thread that wrote them (`/tmp/w/...`, `/tmp/k/...` for the Kokoro voice model). Set those paths for your own machine before a run.

This is not the Blender story engine of `../../story-kit/`. That one renders with Blender; this one films a three.js page with Playwright (a library that drives a browser).

| File | What it does |
|---|---|
| `index.html` | The page. It loads the scene named after `?` in the address (for example `index.html?t1b`) and exposes `F(t)`, which draws the frame at second `t` at 1080 x 1920 |
| `lib.js` | Drawing helpers shared by every scene: the canvas, captions, easing, the model loader |
| `kit.js` | Characters and cats: faces from the eye and mouth sheets (`cozy_*.png`, `girl_*.png`), expressions by name, mud and lather on a cat, the game icon (`icon.png`) for the end card |
| `sets.js` | The rooms a scene stands in (spa inside, wash room, the front) |
| `export2.py`, `export4.py`, `ex5.py`, `ex6.py` | Blender (`bpy`) scripts that turn the game's own model generators in `assets/clean-a-cat/blender/` into `.glb` files and write `npc.json` (sizes of each figure). `export4.py` runs the top of `export2.py`, `ex5.py` and `ex6.py` (the Legendary cats) the top of `export4.py` |
| `voice5.py` | Reads a script file (`who|pause in seconds|line` per row) with Kokoro (a free speech model that runs locally) and writes the voice track and `<scene>.json` with every line's start and end. `--adam` picks the deeper main voice |
| `shoot5.js` | Films a scene: `still <t>...` for single frames, `mids` for one frame per shot, `cues` to write the sound cue list, or `clip <from> <to> <folder>` for a run of frames at 30 a second |
| `mix3.py` | Mixes the voice, the music and the sound effects the scene's cue list names, all from the game's own audio in `assets/clean-a-cat/audio/` |
| `voice6.py` | The clean story voice (issue 4160), use this for new stories. Same script file and same `<scene>.json` as `voice5.py`. English sounds come from misaki (the phoneme library Kokoro was trained with), the trend sound is made by playing a normal read faster like a tape, and the track gets one gain. `--voice`, `--semis`, `--pace`, or `--engine supertonic --sid`. Why and how it was checked: [trend voice notes](../../trend-voice-2026-12-23.md) |
| `mix6.py` | The mix for `voice6.py`: same cue list as `mix3.py`, no compressor on the voice, the effects limited on their own, -16 LUFS |
| `stt.py` | Checks a voice track by reading it back with a speech to text model, to catch a line the voice said wrong |
| `sheet.sh` | Tiles frames into one sheet to look at ([video-edit-checks](../../playbooks/video-edit-checks.md) section 1) |
| `grime.js` | Helpers for a dirty cat story: a coat of mud, paint, cake or stone that comes off in blocks where the sponge goes, a cat in the tub, the sponge and the reaching arm, sparks, smoke and twinkles. Used by every story since `storm-cat` |
| `ex7.py`, `ex8.py`, `ex9.py`, `exg.py` | More models: the striking cats with their dirt parts, the walking white tiger, the walking Clockwork cat, the garden and the town. Each runs the top of `export4.py` |
| `film.sh` | Does a whole scene in one go: films it with three workers, writes the cues, mixes and joins (about 2.5 minutes for a 25 second video). Run it after the voice |
| `join.sh` | Only joins the frames and the sound again, after filming a few frames anew with `node shoot5.js <scene> clip <from> <to> ff_<scene>` |
| `fin7.py` | Reads every line back from the finished video, with the music and effects in, and prints the script line beside what the speech model heard. Uses the top of `stt.py`; set its scene names |
| `first/` | The first engine (`lib.js`, `shoot.js`, `mix.py`, `export.py`), which the three videos with no voice run on: `wash-the-muddy-cat`, `which-cat-first`, `christmas-box`. It uses this folder's `index.html` |

## A run
Needs: Node with `three`, `@fontsource/fredoka` and `playwright`; Python with `bpy` for the models, `kokoro_onnx`, `soundfile` and `numpy` for the voice; ffmpeg.

1. Make a work folder with `index.html`, `lib.js`, `kit.js`, `sets.js`, the five pictures, the video's scene (`.js`) and `node_modules`.
2. Models: run the export scripts with Blender's Python, or copy the `.glb` folders from the shared folder (`work/3870-simple-videos/test-1/src/glb4/` is the newest set, with its `npc.json`). `kit.js` here reads `glb4/`.
3. Voice: `python voice6.py t1b --voice am_adam --semis 3 --pace 1.17`, the voice Derek picked (reads `t1b.txt`; needs Python 3.12, see the [trend voice notes](../../trend-voice-2026-12-23.md)). The older stories used `python voice5.py --adam t1`.
4. Look first: `node shoot5.js t1b mids`, then tile the frames with `sheet.sh` and read the sheet.
5. Film: `film.sh t1b` does this whole step. By hand: `node shoot5.js t1b clip 0 <last frame> <folder>`, write the cues with `node shoot5.js t1b cues`, then `python mix6.py t1b` (`mix3.py` for the older voices) and join frames and sound with ffmpeg.
6. Run the checks in [video-edit-checks](../../playbooks/video-edit-checks.md) before anyone sees it.

## What changed between rounds
The three stories (`the-muddiest-cat`, `ember-hates-baths`, `the-present-that-sneezed`) were filmed with the round 4 `kit.js`, which reads its models from `glb2/` and has no fluff parts; the `kit.js` here is the newer one from `four-years-no-bath`. To rebuild a story as it was, take `kit.js` and the older voice scripts (`voice2.py`, `voice3.py`, `mix2.py`) from the shared folder, `work/3870-simple-videos/round-2/` to `round-4/`. They were left there on purpose: the engine goes in the repo once, as its newest version.

Back to [all videos](../README.md)
