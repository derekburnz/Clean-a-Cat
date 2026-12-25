---
name: second-builder
description: Second Builder pass: any two builds (issue 4049, anyTwoBuilds, PR 4058) and a second builder figure (issue 4050, builderTwo)
---
Follow-ups of builder-one.md (issue 4016). Coordinator's call 2026-12-22 on Derek's standing word ("go with you reccomendations where decisions needed"): do both. Derek has NOT seen either; both stay off on live until he has seen them on dev.

anyTwoBuilds (issue 4049, PR 4058, gameplay):
- The pass ran one station build plus one room build. Now any two builds, never more than two, only with the pass.
- Save shape pick: `BuildRules.SLOTS` = station, room, extra. `extra` is the Second Builder's slot: a second build of a kind whose own slot is busy goes there. Why a third key and not the other kind's slot: `cleanBuilds` drops a known item in the wrong slot as broken, while a slot a server does not know is parked whole by saveKeep, so an older server loses nothing.
- `extra` is read and finished whatever the switch says (switch off never strands a build).
- Rules: `BuildRules.blocker(builds, slot, isOn, builders)`, `buildOf(builds, id)` (build and its slot), `count`. Every reader finds a build by item, not by slot (BuildService, StationService, BuildViewRules, BuildBoardController, BuildReadyRules.pick, BuilderAwayRules.busy).
- Back door Finish sends the slot from player attribute `HotelBuildSlot` (server sets it).
- Bug caught by a spec before the push: with the extra slot free the SAME build could be started twice and charged twice (its own slot being busy used to refuse it). `canStart` now checks `buildOf` first.
- Not touched: SaveSchema.luau and DataService.luau (shared files; SaveSchema does not check build keys, its comment still names two keys).

builderTwo (issue 4050, PR 4061, animation; needs builderOne, builderAway, builderMove and the pass attribute `Pass_SecondBuilder`):
- Server unchanged (one builder drawn). On the owner's device BuilderRounds keeps a LIST of rounds, one per running build, at most two; each has its own copy, site and toolbox copy. `most()` = builder figures allowed (1, or 2 with switch and pass); rounds + lent + walking home never pass it.
- BuilderPuff holds a list of copies walking home (`setMost`, `take(near)`, `isLeaving`).
- A finish scene asks `BuilderRounds.take(at, item)` (BuildMoment.borrow(plot, at, item)): the round of that build, else the nearest copy walking home, else none while a builder is free (the scene clones its own, `cover` counts it), else the nearest working one, who goes back after.
- Sites: a counting model (EndsAt) is a build's own by name (BackDoor is CatHotel's), or by an EndsAt no other running build has. Two builds with the same EndsAt: the time tells nothing.
- A second copy starts 2.5 studs along its own path from the board (never sideways: the board is by the left wall).
- Builder check now 65 checks (`two:` moments: both, redraw, scene, busy, own, any, nopass, ends); with builderTwo off 58 pass (pass shows one builder); self test (builderOne off) must report a `two:` check too. About 2 minutes.
- Known limit: two builds at the very same spot would walk the same round. Not seen in Studio.

Traps:
- One thread branch, so PRs go one after the other. Work ahead in a second folder: `git worktree add -b local/x /home/user/other <commit>`, symlink tools/cloudcheck/node_modules, and cherry-pick onto the thread branch after `newbranch.sh`. Never edit the main folder while prepush runs there.
- The check's fake builds all had one endsAt: a site matched by time alone sent both builders to the back door. Give test builds their own ends.
- `Types Model and Instance cannot be compared with ==` in analyze.mjs: cast one side to Instance.
