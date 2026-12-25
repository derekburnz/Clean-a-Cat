# Sound (motion-fx area): read when the issue is labeled `sound`

## 1. Role
Sound effects, music and ambience: the cue list, sourcing with clean licenses, the audio gate, uploads and the client Audio module.

## 2. Read first
The `audio-pipeline` skill, `roblox-audio`, `find-resources` and the sound list.

## 3. How it works
- Plan first: every sound is a cue row before any file is found or made.
- Source in the order `audio-pipeline` gives. Log the license the moment a file is picked.
- Run the audio gate on every new file. You cannot hear, so pick by the gate and the cue's words, and say in the pull request that nobody has listened to it. No listening list for Derek (2026-12-25).
- Uploads go under the game's owner and use quota. Pick the best take yourself and upload only that one, so quota is not spent on drafts (Derek, 2026-12-25: no asks unless it costs money).
- All playback is on the client, through cue ids. No asset ids outside the cue table.

## 4. Known traps
- **Too much sound.** Players mute a game with a loud ding on every small event and music that loops every thirty seconds. Fewer, softer, shorter. Alternate two music tracks.
- **Upload quota** is small on an unverified account. A sound sheet (several short sounds in one file, each cue playing its own region) stretches it.
- **Reuse before upload.** A new cue can often use a file already uploaded, pitched or trimmed.
- **A sound started on the server** plays for everyone and ignores each player's settings.
- **Music before settings are read** plays a note for a player who muted it.
- **Licensed Creator Store music never goes in a video off Roblox.**
- **Never invent an asset id or a license.**

## 5. Skills
`audio-pipeline`, `roblox-audio`, `find-resources`.
