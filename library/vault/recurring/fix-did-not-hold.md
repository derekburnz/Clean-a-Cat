---
name: fix-did-not-hold
description: A fix merges and passes its test scene, but Derek does not see it in the running game and has to ask again
tags: [vault, recurring, gameplay, ui, motion-fx]
areas: [gameplay, ui, vfx, animation, model, sound, design]
match: ["every copy", "other builds", "keeps repeating", "did not hold", "asked again", "reported again", "second report", "third report", "earlier fix", "still not", "still shows", "still showing", "still missing", "still there", "still puts", "still sits", "still happen", "still in this"]
---
# A fix that did not hold in the real game

**Area:** all code and look work

**Keeps happening:** The fix is tested only where it was written: a gate scene with made up data, one screen size, a fresh save. The running game differs. The switch is off, or needs another switch that is held. A setting or an older save takes another path. Real data is longer or lands later than the scene's. The narrowest reading of the ask was built (only the finished boxes, not every box). Or live still runs older code. The issue closes on the merge, so nobody looks again until Derek does.

**Seen:** the 2026-12-22 audit of his asks (issue 4002, [asks audit](../../../docs/reviews/2026-12-22-asks-audit.md), "Asks he had to repeat"). Derek that day: "tons of stuff i mentioned were not completed". Asked three or four times: the bow outline (3326, 3499, 3736, 3904), Crates window pictures loading in (3584, 3649, 3722, 3874), the Take button (3296, 3491, 3568, 3629, 3732), CatPass lag on open (3376, 3520, 3601, 3762), empty space in menus (3595, 3646, 3764, 3895), advent doors (3578, 3579, 3802, 4008), slow join (3547, 3718, 3997). Asked twice: packs at 199 (3389, 3998), Cat Hotel at Spa Level 2 (3368, 4000), tool prices (3362, 4014), the muddy cats goal (3369, 4009), the cat turning in the scrub (3788, 4019), goal card edge (3531, 4004), Index scroll bar (3513, 4003), Index top row (3931, 4001), the Spa button (3767, 3885, 4005), build finish cameras (3725, 3944). Since the audit: nothing loading after Skip (3285, 3997, 4178). Fixed in one copy only: the second back doorway, three asks until every plot model was walled (3665, 3727, 3962: "it keeps repeating"); the tub build's finish faults, then "make sure the tub issues are not on other builds" (4142, 4159). Nightly: PRs 5148 (2026-12-30).

**Check, every bug fix** (issue 4069): write the test or gate scene first and see it fail, then fix, then see the same one pass. A test that passes without the fix proves nothing. When code cannot show the bug (Studio only, a device, timing), the PR says so and how it was checked instead.

**Check, a repeat ask:** The issue is a repeat when its Owner's words say "still" or "again", or its Related issues name an earlier fix. Then read skill `root-cause` first (issue 4250): the cause in one line before any fix, and after three failed fixes change the design. And:
- The PR names the earlier issue and PR and says in one line why that fix did not show in the running game.
- Its test starts from his report: the same screen, device size, save state and switches as dev. It fails without the new change and passes with it.
- The ask is read at its widest plain meaning. Anything left out is written on the issue under Where it stands, never dropped.
- The issue's "How to check on dev" is a step Derek can do in a minute.
- **Every copy:** a thing that exists more than once (each plot model, an empty and an owned spa, every build and tier, both towns, each window that shares a part) is fixed in all of them. The PR lists the copies it searched for and the test walks each one.

**Who checks:** Author; Review-QA (should).

**Why it matters:** Each repeat costs Derek a test run, and his trust that a closed issue means done.

Back to [checks](../checks.md) · [vault home](../README.md)
