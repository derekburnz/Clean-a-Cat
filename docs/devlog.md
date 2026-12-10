# Clean a Cat devlog

## 2026-12-10: first weekly retro (issue 2682)
- A read-only pass over a week of Claude Code sessions on Derek's PC (14 files, 2026-12-02 to 12-10; 168 tool errors). Our own summary, no chat text. Guide: library/areas/sync/retro.md.
- No correction from Derek repeated; the cost was in Studio work. Top findings: sleeps refused 18 times, about 20 Studio script errors from guessed instance paths, helpers re-pasted about 10 times a session, a wrong video capture rule that made page video takes get redone on 4 days, the pre-push link check skipping on Windows, gh quoting from PowerShell, and a stale Studio version path.
- Fixed in the sync guide (this PR): no-sleep and switches-before-Play traps, real instance paths, the capture recipe, py -3 and gh from Bash, the Studio version folder.
- Filed: 2693 (pre-push Python fallback, tools), 2694 (recording guide recipe, motion-fx). Left for the next PC session: a qaHelpers.luau beside qaWalk.luau so helpers load in one paste.
- Verdict: worth running weekly while Studio work is heavy; about one PC session of usage.

## 2026-12-08: live version 87, one spa per player
- Live place version 87 from commit aefda21 (PR 2303, issue 2300), published on Derek's words: "when those server sizes are fixed and things like that, then push that to live game." No switch changed, no server restart; it reaches new servers only.
- Server size on live went from 50 to 6, one player per spa plot. Dev was already 6.
- A joining player now only ever gets a free spa. If all six are taken, they wait a few seconds for one, then see "This town is full" instead of sharing a spa.
