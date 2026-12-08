---
name: page-video
description: Store page video (issue 1798): where the cut lives and the edit tools
---
- Final cut v2 (2026-12-08, Review-QA passed, Derek to watch; not uploaded): shared folder Motion-FX-Agent/page-video-final/ (README, shots.txt, music WAV). Takes: Motion-FX-Agent/page-video-takes-2026-12-08/ (launch build 77bec4d).
- Derek's notes on v1: no mouse cursor, better music, stronger score card moment, less dull ending.
- Studio takes always show the OS arrow over the game's yellow hand and red click rings. Tools in Motion-FX-Agent/video-tools/page-video/: nopointer.py (template arrow_tpl.png) and noring.py paint them out.
- Outside music sites are blocked from cloud threads. trailer_music.py builds a cue from the game's own synth (assets/clean-a-cat/audio/synth/music.py).
- Review-QA flags any Starter Pack card, Robux price or coin count in frame: crop the HUD out.
