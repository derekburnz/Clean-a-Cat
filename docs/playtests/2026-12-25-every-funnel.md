# Every funnel on live 118 since the ads began

Issue 4484, read on the morning of 2026-12-25 (about nine hours after the ads started). It goes on from the [first look](2026-12-25-ad-players-first-look.md). This repo is public, so there are words here and no player numbers. Live was not changed.

## Answer

- **The big loss is before minute five, not later.** Most who leave go in minutes one to three (issue 4483 owns those minutes).
- **One thing after that is really broken: the Winter Bells booth.** Its short intro waited while any cat stood at the counter, and one nearly always does, so it almost never played. Fixed behind the switch `introDoorCat` (issue 4485).
- **Those who stay keep pace.** At least half as many players have hired Jo as have played five minutes, about when our scripted play test gets there. Some may have hired him later than that: the funnels compare counts, not the same players.
- **After ten minutes there are too few players to judge.** The sections marked "few players" are hints, not findings.

## Funnel by funnel

| Funnel | Where they drop | Cause | What was done |
|---|---|---|---|
| Joining and the opening | No step loses many | None needed | Nothing |
| Washing, first session | No step loses many | None needed | Nothing |
| Goals: the first quest | Between one paid wash and its Claim: bad. Fine by five minutes | Not known: left, or did not see the Claim | `claim_wait` now times it (issue 4486). The arrow `firstClaimArrow` waits for the first answers (issue 4475) |
| Goals: Jo, the play gift, buying shampoo | Bad, few players | Not known. Time played cuts these too | Read again |
| Shop | Few tap a second tab or an item's info, few players | Probably no fault: both are choices, and both are still reported by the window's code | Nothing |
| Starter Pack | Seen, mostly not opened | Probably no fault: a paid offer beside the money. Nothing pops open by design | Nothing |
| Winter Bells | Before the first bells, then before the booth | First bells come with a wash, so that step also counts everyone who left before one. The booth: the intro above | Fixed on dev, issue 4485. How much of the drop it explains is not proven |
| Crates | No funnel of their own. The crate goal is past what players have reached | Too early | Read again |
| Builds | Before Jo level 2 and spa level 2, few players | Too early. Steps 15 to 30 of `onboarding_v3` read too high on 118 | Read again |
| Coming back | Day 2 needs a night first | Too early | From 2026-12-26 |

## What to read next

- From 2026-12-26: `session_end` and the other custom events (what players were doing as they left) and day 2.
- The live push of 2026-12-25 changes the wash funnel to `wash_v4`. Compare before and after only on `goals_v2`, `playtime_v3` and Retention.
- `claim_wait` answers on live only once a later live push carries it.

## How it was read

`health.yml` with `since` 2026-12-25T02:57, which now also prints "The other funnels" and how far the quests are by time played. The Creator Hub pages were not looked at: the PC was offline.
