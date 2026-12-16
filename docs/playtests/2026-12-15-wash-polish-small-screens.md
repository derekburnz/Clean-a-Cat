# QA: wash polish on phones and small screens (2026-12-15, issue 3202)

Range: PRs 3116 to 3227 (the day's wash loop polish, rounds 1 to 6). All in the cloud, no Studio. Derek's own playtests come after this pass. Method: project memory `deep-qa-pass` (issue 3045).

## Result in short
- Nothing found that stops a wash. No new remote, no save change, 28 new switches all in order.
- Fixed: the waiting cat faces on small phones, three gate scene faults that had main's full check red (and so the live push blocked), and a first fix for the doubled step words Derek saw on his phone.
- Filed: two layout bugs at sizes no nightly check covers (a TV in dev's state, Largest text on small phones).
- Not done: the whole UI gate at the six extra sizes. That run was stopped at the two hour limit before it wrote results. In its place the 151 wash, recap and HUD scenes ran at those sizes.

## What was checked
| Check | Result |
|---|---|
| Quick set on main (types, selene, stylua, 3330 tests) | pass, on every PR below |
| Switch sweep, 28 switches added in the range | each off by default, read by code, with its go-live file; none needs a switch dev holds off |
| Code read: remotes, saves | no new remote, no save field; server changes only in SpaService (hold pauses), FigureService (seated places), NotifyAskService, CounterMatService |
| Full check on main, 18 gated sizes (GitHub runs 49676556323, 49676783252) | red: RecapPick scenes at 10 default sizes and 5 dev state sizes; RewardBurstCoins and WashHintPhoto at every dev state size. All three were scene faults. Last night's run (28a2a4e) was green |
| 151 wash, recap and HUD scenes at Studio iPhone 14 (749 x 388), tablet (1180 x 820), console, Largest text at 844 x 390, 667 x 375 and 705 x 338, all in dev's state | Studio iPhone 14, tablet and Largest text at 844 clean; findings below at the other three |
| Recap scenes at all 18 gated sizes after the face fix | pass |

## Fixed
| What | PR |
|---|---|
| Waiting cat faces beside Next cat (`recapPick`): 667 x 375 showed none and 705 x 338 one. A tight look (faces 45 real px) is used only where it shows more faces: now two at 667 wide and three at 705 | 3208 |
| Design note for the waiting cats said "not built" and named the wrong switch (issue 3201) | 3204 |
| Main's full gate, RecapPick scenes: counted pieces of switched-off screens and a tool row an earlier scene left up | 3209 (the live push thread; my copy, 3210, closed) |
| Main's full gate, RewardBurstCoins: the RecapCalm scenes left a crate popup waiting, which `popsWait` brought up scenes later. WashHintPhoto: `washNoWait` hides the photo hint on purpose, and dev's state pins it on | 3215 |
| Derek's phone test: step words (Foam!, Scrub!) looked like text lay over them (issue 3226). New off switch `stepLineRow`: picture and word in a row, no padding on the word's label. The cause is a best guess (the padding `kidWords` added, with the letter-hole plugs drawn inside the label); the gate cannot show it. Needs a look on dev on a phone | 3230 |

## Filed
- Issue 3234: on a TV in dev's state Suds's tip card runs 23 px off the right edge, its button cut.
- Issue 3235: at Largest text on 667 x 375 and 705 x 338 the wide recap card's row words run into their amounts and off the screen, and fewer faces show than its scenes expect. After issue 3223 (recap placement).

## Lessons
- A day of scene-only gate runs (all a cloud thread can finish) let three order faults through; only the full run on GitHub shows them. Before a live push, read the dev state jobs of the dispatched full check too: they finish last.
- A gate scene that leaves something waiting (a held popup, a tool row) breaks a later scene, not itself. A scene file's `close` runs after every scene: put the tidy-up there.
- A whole-gate run at six local sizes does not fit the two hour background limit on four cores. Run three sizes at a time, or the scenes for the day's work.

## Still open for Derek's playtest
First wash camera, the faces beside Next cat, and the step words on a phone (issue 3226). None was seen in Studio or on a device in this pass.

Pictures and the run log: shared folder `work/3202-wash-polish-small-screens/`.
