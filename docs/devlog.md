# Clean a Cat devlog

## 2026-12-08: live version 87, one spa per player
- Live place version 87 from commit aefda21 (PR 2303, issue 2300), published on Derek's words: "when those server sizes are fixed and things like that, then push that to live game." No switch changed, no server restart; it reaches new servers only.
- Server size on live went from 50 to 6, one player per spa plot. Dev was already 6.
- A joining player now only ever gets a free spa. If all six are taken, they wait a few seconds for one, then see "This town is full" instead of sharing a spa.
