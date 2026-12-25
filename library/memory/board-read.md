---
name: board-read
description: Readable What's new board (issue 3315, switch boardRead): Derek's ask, design, update file fields, traps
---

Derek 2026-12-16 9:15 AM: the What's new board must read straight off the board with no Look press; Look only shows more detail; the picture bubbles were "not that obvious"; more text is fine here ("kids probably wont care as much"). An event can show mini square pictures on the board.

Design (a thread's picks, not yet Derek's call), switch `boardRead`, off by default:
- Board face: three rows at most. Each row has a picture, a big headline, one sentence and a date in words ("Dec 15"). Everything goes by date, newest first, a running event (an update with `last`) too; it only adds up to four small squares (Derek 2026-12-22: "organize whats new by date advent calendar should not be at top", issue 3891; before that events were pinned first). Small fixes do not take a row; one foot line counts them ("Plus 8 small fixes this week. Look to read them.").
- Look window: a card per update with longer words, then "Small fixes" as a short list, then the ideas tiles as before.
- Update files in `src/shared/BoardUpdates/` take optional `line` (60 letters), `more` (170), `pics` (4 icon names), `small = true`, `last = "YYYY-MM-DD"`. Every existing file has a `line`. New update files should add one.
- Files: `shared/BoardReadViewRules.luau`, `client/UI/BoardReadView.luau`, code map `board-read.md`, mockup `assets/clean-a-cat/ui/screens/board-read.html`, pictures in shared folder `work/3315-board-read/`.

Facts and traps:
- The board screen is only 5.4 by 5 studs (486 by 450 px). Three rows is the limit for text read from a walk away.
- The board's SurfaceGui is not under PlayerGui, so warmTheme does not recolour it. World board text needs the warm ink set by hand.
- Event squares use uploaded icon names only. Real in-game screenshots need a group upload through the image gate first, then an icon name.
- Derek 2026-12-19 7:39 PM ET: the What's new window should close when walked away. Board has no drawn ring, only the Look prompt (10 studs). Switch boardLeave (issue 3569, PR 3585): a Look-opened window closes past 12 studs (BoardController.watchLeave).
- The Board window's X meets the coin pill on the A06 size at default switches (old tiles too); `windowFit` (on in dev) clears it. The gate scene sets it.
