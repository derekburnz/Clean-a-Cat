# Six free GitHub repos (Instagram carousel)

- Creator: theopenstack, posted 2026-12-09
- URL: https://www.instagram.com/p/DgucMKMEmYs/
- Read: 2026-12-20 in Derek's PC Chrome, view only (caption plus the six slides)
- Trust: a promo post (comment bait, a paid course link). Star counts are the post's claims.

## The six
| Repo | What it is | For us |
|---|---|---|
| Anil-matcha/Open-Generative-AI | One app for many paid video and image models | No: each model needs its own paid key; we make images in Google Flow on plan credits |
| AgriciDaniel/claude-ads | A Claude skill that audits ad accounts (Meta, Google, TikTok, LinkedIn) | Not now: we only run Roblox ads |
| Fincept-Corporation/FinceptTerminal | Free finance terminal | No |
| Vibe-Trading (HKU) | Trading agent | No |
| Camoufox | A browser made to dodge bot blocks | No: our rule is to ask for another route when a site blocks reading, not to dodge it |
| HyperFrames (HeyGen) | Writes a video as a web page, then renders the MP4 | Maybe: could make social reel drafts and store page text overlays from code. Also listed in `../../past-work/instagram-2026-12-07.md` |

## What it means for Clean a Cat
- Only HyperFrames is worth a look, for social video drafts. Follow-up: a tools issue to read its code and license, with nothing installed without Derek's OK.

## HyperFrames verdict (issue 3686, 2026-12-20, read only)
Read a shallow clone of `heygen-com/hyperframes` (main at 1bdf01f, CLI 0.10.57). Nothing was installed or run.
- **What it is:** a Node CLI (`hyperframes`) plus agent skills that turn an HTML page with seekable animation (GSAP) into an MP4 by capturing frames in headless Chrome and encoding with ffmpeg. It can also lay captions, titles and music over your own footage. Its hosted Studio and agent need a HeyGen account and credits; we would not use them.
- **License:** the code is Apache 2.0, free for commercial use. Studio uses mediabunny (MPL-2.0), which we would not ship. Its bundled sound effects are Pixabay Content License (free, no credit needed); some registry blocks carry their own notes, so check each block's `registry-item.json` before using one.
- **Needs:** Node 22.19 or newer (the cloud has 22.23), ffmpeg (present in the cloud), a Chrome it fetches or one we point it at. Anonymous telemetry is on by default; `HYPERFRAMES_NO_TELEMETRY=1` and `DO_NOT_TRACK=1` turn it off and must be set before any run. It installs from npm, so a PC trial needs Derek's OK.
- **Does it beat `library/areas/motion-fx/video-tools/`?** For cutting gameplay footage, no: our ffmpeg scripts already do speed ramps, music sync and sound effects, and a gameplay clip is the product. For text cards, countdown or "new item" title overlays and animated captions on top of a clip, probably yes, because overlays become editable HTML instead of ffmpeg drawtext strings. It is a drafts helper, not a replacement.
- **Verdict: trial with Derek's OK, low priority.** Trial plan: one 10 s countdown reel overlay (see `../../past-work/countdown-reels-drafts-2026-12-09.md`) rendered on the PC with telemetry off, compared with the ffmpeg version for time spent and look. Skip if the render needs more than `npx` plus the existing Chrome. Not for the Roblox store page video (Roblox wants plain gameplay previews, see `page-video`).
