---
name: wash-music
description: Upbeat song during the wash (issue 4021, washMusic, PR 4027): song, fades, upload
---
- Derek 2026-12-22: a different, upbeat track in the washing minigame, "like the homepage video". Homepage video = store page video; its song is our own Snow Bells.
- State 2026-12-22 7 PM ET: PR 4027 merged, on in dev. Code is in live 106 with washMusic OFF; live on only on Derek's word. Asset 96107591440578; moderation said Reviewing at upload, approval not checked since. If the calm song keeps playing in a wash on dev, check moderation first.
- Song: Bubble Rush (CleanACat_Music_WashA.ogg, 94 s loop, 122 BPM), Snow Bells tune and band as a whole song, made by assets/clean-a-cat/audio/synth/wash_music.py. Levels are measured only; not heard in a wash in game yet. Listening mp3: shared folder work/4021-wash-music/.
- Code: Audio/WashMusic follows Spa/WashView; Audio.setWash fades 1.2 s, pauses the spa song and carries it on after. Spa song stays until the wash song has loaded. A song picked in the music player stays on.
- New sound upload order: Review-QA's allow list PR merges, then upload-asset.yml on main (type Audio, branch input), then push the id.
- Checking Audio/init.luau without Studio: run it in @luau-rs/luau with stand-in Sound and TweenService objects (sound volumes and play state per step); specs can't use Instance.
