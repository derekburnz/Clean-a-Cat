# Wash length check (issue 1495), 2026-12-02

Answer: the target holds with a lot of room. A level 4 hand wash with the starting tools is about 25 to 30 seconds, well under the 50 second line. No fix is needed. What is out of date is the tuning doc, which still describes 8 to 10 steps for level 4.

## Times (main at 9083c9f, washPace on, as in dev)

| Cat | Steps on the bar | Starting tools | Best tools and builds |
|---|---|---|---|
| Level 1 Common | scrub, brush, bow (3) | about 11 s | about 8 s |
| Level 4 (Epic or Legendary) | scrub, brush, bath (lather then rinse), claws, bow (5) | about 25 to 30 s | about 18 to 21 s |

How: each hand step asks for about 4 to 5 seconds (`WashPace.ON`: 8 brush strokes at a 0.45 s gap, 26 studs of lather swirl, 4 paws at 0.8 s for claws, 2 studs of rub per mud patch). The bath is two halves (lather about 4.5 s, rinse sweep about 3 s). Level 4 carries the most mud patches (up to `ScrubRules.MAX_PATCHES` 20, 80% cleared pops the rest), so its scrub is the long one, about 6 to 7 s. The bow is about 2 s. Best case: each tool level is 15% quicker on its step (`tool.levelSpeed`, two upgrades) and builds add at most 30% hand speed (`CatalogueRules.SPEED_CAP`, the rinser among them).

No step repeats back to back: the bar order is scrub, brush, bath, claws, bow (`DirtRules.steps`, `DirtRules.EXTRA_NEEDS`), each kind once.

## Sources
- `src/shared/WashPace.luau` (per step work, issue 865, Derek's "around 4-5 seconds each minigame")
- `src/shared/DirtRules.luau` (`EXTRA_NEEDS`: level 2 adds smell, levels 3 and 4 add claws; `steps` counts the bow and leaves out wet)
- `src/shared/CatRules.luau` (`needs`: Common mud and tangles, rarer adds wet, which is the dryer's look and not a step)
- `src/shared/ScrubRules.luau`, `src/shared/CatalogueRules.luau` (`SPEED_CAP` 0.3)
- `docs/design/clean-a-cat/tuning.md` rows `dirt.steps.*`, `dirt.stepSeconds`, `wash.paceSeconds`

## Caveats
- These are the design's per step estimates, not a stopwatch. A real phone run (Sync-Agent, iPhone 12 frame) should time one level 4 wash when Studio testing is back.
- Level 4 is now 5 bar steps, not Derek's original "3-10". Level 3 and level 4 have the same steps; level 4 only has more mud. That is fine for pace, but it means level 4 pays x2.0 against x1.6 for about one extra second of scrub, so level 4 is the best coins per second.

## Follow ups for Design
1. Correct `tuning.md`: `dirt.steps.*` to 3, 4, 5, 5 bar steps and `dirt.stepSeconds` to the 4 to 5 s of `wash.paceSeconds` (docs only, Design's own file).
2. Re-run the guard rail sum in tuning.md with the shorter player wash (a Common level 2 cat is now about 18 to 20 s, not 36 s). Workers then make a smaller share of the player's coins, which keeps the rail true, so this is a wording fix, not a balance change.
