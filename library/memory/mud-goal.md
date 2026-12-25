---
name: mud-goal
description: Muddy cats goal stuck on 1/2 (mudSure, 4009) and the 1 crate goal (crateGoal, 4024)
---
- Derek 2026-12-22 5:26 PM ET: "wash 2 muddy cats goal doesn't work stuck on 1/2". dirtyGoal was already on, so it was not enough. Causes read in the code (not replayed in game): only dirt level 3 and 4 counted while level 2 looks muddy since lowDirt; helpers took the one muddy cat; Go pointed at the first cat.
- mudSure (shared/MudGoalRules): level 2 and up counts for this goal only (quests and awards keep 3 and 4), helpers leave the muddiest waiting cat, Go points at it.
- Derek 5:32 PM ET: open 3 crates should be 1 crate, and no arrow to Pets unless a crate is held. crateGoal (shared/CrateGoalRules): goal swapped in place, pay kept at 60. With none held Go leads to the free pet stand until the group gift crate is taken, then the Market (thread's pick).
- crate1 ("Open a crate", earlier goal) still points at Pets with no crate; left as is.
- Not yet seen in Studio or on dev.
