---
name: mat-stay
description: Counter mats always shown (issue 4192, matStay, PR 4207): Derek's call, what replaced it
---
- Derek 2026-12-23 9:21 PM ET, bug run: "the mats the cats are sitting on the counter disappearing looks weird they should just always have a mat place on counter for all possible slots". This REPLACES his 2026-12-13 call (issue 3131, switch emptyMatHide: "there's a beige, looks like a spot for cat that's not in use. I think we can just remove that"). Do not hide empty mats again.
- Cause: server CounterMatService set Transparency 1 on a mat while its place was empty (emptyMatHide on).
- Fix: switch matStay; while on, CounterMatService hides nothing and restores every mat (CounterRules.matsHide). emptyMatHide may stay on, matStay wins. No new parts, no remote, no save.
- "All possible slots" read as every place the counter has: counterGrow takes an unbought place's counter piece, barrier and mat out together, so its mat arrives with the piece. A mat with no counter under it would float. My reading, not confirmed by Derek.
- Not seen in the game yet at the time of writing, only code and spec.
