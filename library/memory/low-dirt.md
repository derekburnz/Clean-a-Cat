---
name: low-dirt
description: Level 1 and 2 cats showing more dirt (lowDirt, 3787) and the scrub clean-side turn (turnClean, 3788)
---
- Derek 2026-12-21 10:01 AM ET: "on the lower dirt levels its not showing as much so fix that". Issue 3787, switch lowDirt.
- Cause: level 1 kept only 4 paw patches and one brow corner smudge (paws hide under tub water and behind the counter); film 34% at paws, half on the head.
- Fix: DirtRules.LOW_PIECES moves four front patches one level sooner by `_MudNN` number (same on sit and walk coats): 1 cheek and 7 bib/chest join level 1, 3 brow splat and 10 right side join level 2. Every trim and keeps call reads DirtRules.pieceLevel. Film LOW_LEVEL 42/47% (was 34/42). No model rebuild. Level 1 and 2 scrubs get 2 more patches each.
- Rejected: just raising the film to ~55%: the coat reads as dyed brown, against Derek's 2026-12-16 "patches, not coat the whole cat".
- Limit: Dirty1/Dirty2 card pictures still show the old patches (only a re-render would match).
- Look check method: /tmp venv with bpy 5.2 (pip "bpy==5.2.*"), filthy_sheet.py trim plus a port of GrimeCoat.amount; sheets in shared folder work/3787-low-dirt/.
- Derek 2026-12-21 same hour: "cat not always turning even tho done all dirt on front side". Issue 3788, switch turnClean. Cause: turnWhenClean ran only on pointer moves, and it and the lift turn were refused within SIGHT_GAP (2 s) of the last turn, never retried. Fix: ScrubController.cleanTurnTick from the Heartbeat every 0.25 s, 1 s after the last turn.
- Both in one PR (one switch each).
- Trap: running stylua on `tests` reformats unrelated spec files; prepush only checks some. Run it on changed files only.
