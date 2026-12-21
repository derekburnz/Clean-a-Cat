---
name: fill-no-lift
description: TabRowStillGiftFirst red at ipadminidev on main 2026-12-21: stale tab fill raised Play gifts (fillNoLift)
---
- Routine upkeep 2026-12-21. Gate: Gift (Free cat) first, then PlayGifts, row moved 96 px at ipadminidev only.
- Bisect: started at PR 3791 (freePetSolo): the Free cat card lost its second gift and footer, 489.5 px vs 75% of the room (493), so it no longer hung from the room top (UNKNOWN_ROOM) and sat in the middle.
- Real cause: PlayGifts' first pass is empty (284) and draws a 268 fill to the frame; next pass its list is 568 but the old fill is still there (designH 864), windowRoom reads it past the bottom and raises it for good (raised.top). Before 3791 the hang from the top hid it.
- Fix, switch fillNoLift (UI/Window room check subtracts fillUsed * scale from over). Not done: changing the 75% rule.
- Debug trick: ui-shim.luau has env.print = function() end; set env.print = print and run uigate with --verbose to see prints. Revert both.
- Bisect trick: git worktree at /tmp/wt with a symlink to cloudcheck/node_modules, run one scene at one size (~30 s).
