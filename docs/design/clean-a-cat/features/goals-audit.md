# Goals audit (issue 2305, 2026-12-09)

Derek, 2026-12-08: "it asked for garden upgrade once, but it wasn't even in the game when I was trying to do it."

Every Next goal step checked against the game on dev's switches (all on but the dev hold list): does the thing exist, can it be done when the goal comes, and does the save really finish it (the server decides, `GuideService` with `GuideRules.state`). The Getting Started line ("Goal 5 / 26") and its seven day row are views of the same step (`GuideViewRules.line`, `GettingStartedViewRules`) and of the check in card, so they follow from this table. `tests/specs/GuideRules.spec.luau` ("every goal can be done when it comes") walks both lists against `BuildRules.canStart`, `BuildRules.offered` and the switches, on both plot sizes, so a goal that asks for a missing or locked build fails the check.

## What was wrong

1. **The Garden on dev is never offered.** `hotelWing` (on in dev) parks the Garden on the big and walk-in plots (`BuildRules.wingParks`), and every dev plot is walk-in. The goal "Start the Garden" still came, could not be done, and as the last fixed goal it stopped the list for good. Fix: a build goal is skipped wherever its build is not offered (`GuideRules.available` with `BuildRules.offered`, the list `BuildService` takes a start from).
2. **Tier goals were done on start.** "Start Spa Tier 2" was done the moment the tier up started, so "Start the Third Tub" came while its row was still dark behind the tier (5 minutes, one builder). The same for Spa Tier 3 before the Fourth Tub (1 hour), the Third Tub before the Cat Hotel, the Fourth Tub before the Garden, and the Waiting Chairs and Wood Counter before Spa Tier 2. Fix: a build goal that a later goal needs is done once the build is finished ("Reach Spa Tier 2", "Build the Third Tub").
3. **Spa Tier 3's pieces were never asked.** Spa Tier 3 needs the Third Tub, the second Counter step and the second seats; the path asked only for the Third Tub, so "Start Spa Tier 3" sat over a tier up that could not start. Fix: two goals before it, "Upgrade the Counter" (60) and "Upgrade the Waiting Seats" (50).
4. **The old list breaks under spaTiers.** STEPS asks for the Third Tub at goal 11, before any tier. Fix: with `spaTiers` on the guide follows PATH whatever `goalPath` says (`GuideRules.pathOn`); on dev both are on, so nothing changes there.

## PATH (goalPath, or spaTiers): the list dev shows

| # | goal | switches | onboarding_v3 | exists | reachable when it comes | completes on | change |
|---|---|---|---|---|---|---|---|
| 1 | Wash a cat | | 24 first_coins | yes | first customer | a hand wash | |
| 2 | Hire Jo | workers | 26 helper_hired | yes | opening gift tops up to his price | Jo in the save | |
| 3 | Open a play gift | playGifts | 27 | yes | 2:00 | gifts got > 0 | |
| 4 | Buy Bubble Soap | toolsBoard | 28 | yes | 30 coins | tool owned | |
| 5 | Build the Second Tub | builds, tubBuilds | 29 | yes | tier 1, 60 coins | built | |
| 6 | Claim a check in gift | checkinCard | 30 | yes | 3:45 | a day claimed | |
| 7 | Wash a special visitor's cat | specialVisitors | 31 | yes | within 30 s (specialGoal) | a visitor's cat washed | |
| 8 | Open a crate | pets | 32 | yes | the visitor's crate | a pet owned | |
| 9 | Give Jo a pet | pets, workers | 33 | yes | after 8 | a pet in a helper slot | |
| 10 | Build the Waiting Chairs | builds, buildCatalogue, waitSeats | 34 | yes | tier 1 | built (was started) | finished |
| 11 | Build the Wood Counter | builds, buildCatalogue | 35 | yes | tier 1 | built (was started) | finished |
| 12 | Wash 5 cats | | | yes | any time | 5 hand washes | |
| 13 | Wash a dirty cat | dirtLevels | | yes | 15% or more of cats are level 3 or 4 | one washed by hand | |
| 14 | Claim a Cat Index reward | indexMilestones | 36 | yes | first milestone | a claim | |
| 15 | Level up Jo | workers | 37 | yes | 200 coins | Jo level 2 | |
| 16 | Reach Spa Tier 2 | builds, spaTiers, buildLines | 38, 39 | yes | pieces from 5, 10, 11 | finished (was started) | finished, new words |
| 17 | Build the Third Tub | builds, tubBuilds | 40 | yes | tier 2 from 16 | finished (was started) | finished, new words |
| 18 | Open the Cat Hotel | builds, catHotel, expansionDoor | 41 | yes | tier 2, Third Tub built | started, or the door open | |
| 19 | Hire Sam | workers | 42 | yes | 1,200 coins | Sam in the save | |
| 20 | Fuse three pets | pets | 43 | yes | day 2 or later | a 2 star pet | |
| 21 | Wash 20 cats | | | yes | any time | 20 washes, helpers count | |
| 22 | Upgrade the Counter | builds, buildCatalogue | | yes | tier 2, Counter step 1 built | finished | new |
| 23 | Upgrade the Waiting Seats | builds, buildCatalogue, waitSeats | | yes | tier 2, seats step 1 built | finished | new |
| 24 | Reach Spa Tier 3 | builds, spaTiers, buildLines | 44, 45 | yes | pieces from 17, 22, 23 | finished (was started) | finished, new words |
| 25 | Build the Fourth Tub | builds, tubBuilds | 46 | yes | tier 3 from 24 | finished (was started) | finished, new words |
| 26 | Start the Garden | builds, tubBuilds, dirtLevels | 47 | small plot only | tier 3, Fourth Tub built | started | skipped where not offered |
| after | Wash N cats | | | yes | any time | N washes | |

The order matches onboarding_v3's path steps 26 to 47 (PR 2377); goals 12, 13, 21, 22 and 23 are not funnel steps. The funnel still logs the "started" steps on start: `GuideRules.state` gives each build goal an `<id>Started` key and `TelemetryRules.v3Facts` reads those.

## STEPS (both goalPath and spaTiers off): the older list

| # | goal | exists | reachable (spaTiers off) | completes on | change |
|---|---|---|---|---|---|
| 1 | Wash 3 cats | yes | yes | washes | |
| 2 | Hire Jo | yes | yes | hired | |
| 3 | Buy Bubble Soap | yes | yes | owned | |
| 4 | Build the Second Tub | yes | yes | built | |
| 5 | Wash 10 cats | yes | yes | washes | |
| 6 | Put a bow on 3 cats | yes (bowTiers) | yes | bows | |
| 7 | Wash a dirty cat | yes | yes | one washed | |
| 8 | Open a crate | yes | a crate from a visitor or the check in | a pet | |
| 9 | Give Jo a pet | yes | after 8 | a pet in a slot | |
| 10 | Level up Jo | yes | yes | level 2 | |
| 11 | Build the Third Tub | yes | Second Tub built | finished (was started) | new words |
| 12 | Wash a special visitor's cat | yes | yes | washed | |
| 13 | Hire Sam | yes | yes | hired | |
| 14 | Claim a Cat Index reward | yes | yes | a claim | |
| 15 | Fuse three pets | yes | day 2 | a 2 star pet | |
| 16 | Wash 50 cats | yes | yes | washes | |
| 17 | Build the Fourth Tub | yes | Third Tub built | finished (was started) | new words |
| 18 | Start the Garden | small plot, or hotelWing off | Fourth Tub built | started | skipped where not offered |

With spaTiers on this list is never shown (finding 4).

## Saves already on PATH

The two new goals sit after Wash 20 cats, so a save past it steps back two goals once. With guideClaim on it may claim Reach Spa Tier 3 or Build the Fourth Tub a second time (800 coins at most, once). A save waiting on a tier goal it had only started now waits until the build finishes.
