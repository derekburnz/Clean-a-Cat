---
name: similar-content-study
description: Derek's 2026-12-22 reel ask: the "score shorts against their channel's usual" study, how to rerun it
---
Derek, 2026-12-22 ET, sent reel instagram.com/reel/DgqsCwAqdcU (deathsteelgame, "I checked 987 shorts"): "go through this video and copy what he did for the checking other similar content and what they do that blows up". Issue 4087, PR 4090.

Where it lives in the repo (keep those current, not this note):
- Method: library/areas/growth/playbooks/similar-content-study.md
- First run (998 YouTube Shorts, 26 channels, seven changes for our next videos): library/areas/growth/similar-content-study-2026-12-23.md
- Reel notes: library/areas/growth/transcripts/2026-12-23/deathsteelgame-987-shorts-notes.md

How to rerun, what was not obvious:
- Needs a thread linked to Derek's PC. The desktop app's browser pane (signed out) can fetch YouTube channel /shorts pages by script: title, views (in accessibilityText) and first frame (i.ytimg.com/vi/ID/frame0.jpg) with no video played.
- Per short pages (length, date) hit a "sign in" wall after a few hundred fetches. Never sign in; partial lengths are enough.
- Run long loops as a background job in the page and poll; a script call times out at 45 s. Loading another page in that tab wipes the data, so use a second tab to play videos.
- The Instagram reel itself read fine through Claude in Chrome (30 s reel, four frame grids).

Open: the seven changes are proposals. Nothing is posted; the first changed video needs Derek's say. short-video-format.md is not changed until our own video confirms them.
