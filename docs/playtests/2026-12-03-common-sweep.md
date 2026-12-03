# QA sweep of the problems we keep catching, 2026-12-03 (issue 1588)

Derek asked for one pass over all the common things we keep catching and fixing. The list of those problems is in `.claude/skills/playtest-report/SKILL.md`, section 7 (PR 1589). This pass checked each kind once.

There were two halves:
- **Code and gate (Review-QA).** I read main and the dev-state UI gate report, with every dev switch on except the held ones.
- **Eyes on (Sync-Agent, Studio on the PC).** Sync played dev 00ce242 (dev version 523) in Studio Play with the same switches, using test purchases only. No save, publish, live change or reset. Screenshots are on the PC, in `Clean-a-Cat-captures/qa-00ce242-2026-12-03`.

Output had no game errors, only known Studio noise (DataStore access off, one wrong-type asset, a plugin version warning).

## Findings and where they went

| Kind (section 7) | Found | Filed |
|---|---|---|
| Read from pictures | Pet perk lines are text only. Day 1 check-in shows a gift box for 150 coins. Lucky Hour uses a plain coin icon. | #1587 (comment) |
| Text fit, phone overlaps | Recap card sits under the side buttons. Shop info buttons sit on the names. The reward popup sits under the controls. The recap X covers the event banner. Check-in labels are cut. The % badge covers Day 2. The Check-in X sits over the coin counter. "New in the Cat Index" sits over the Index window. The Pets window ran off the bottom once. The crate reveal's "Tap to close" sits behind the strip. | #1598 (and comment) |
| Text fit, gate | Outlined words stick out of round pills without the gate catching it. | #1599 |
| Text fit, Pets | Rarity words stick out. The first helper row is cut. | #1586 (comment) |
| First minute | The world is grey for about 8 s. The Starter Pack ad shows before step 1 and covers the opening box. The Check-in card and the pet like card open by themselves. | #1604 (new), #1442 (comment) |
| Wash steps, view | The bow ring is on the bow, not its spot, and the placed bow floats. A grey wall blocks the view. Foam piles in a column on the face. Tub bubbles float at chest height. | #1605 (new) |
| Wash steps, scrub | The last 40% is mud on the back paws at the water line. The second wash starts at 13%. Mouse strokes counted 0% on one run. | #1606 (new) |
| Customers and cats | The counter cats' pose turns 90 degrees and they sink 0.12 studs (reproduced). Customers did not come apart in Studio; Derek's break was on a phone in the published game. | #1595, #1579 (comments) |
| Helper carry | The loaf touches the head in 4 of 205 samples, by at most 0.12 studs. | #1322 (comment) |
| Money and odds | Test buys work. Crate odds show before buying and add to 100 (rule 9 holds). The crate prompt has no picture. Crate rows only show once a crate is owned. With ownerTest on, 3x Coins shows as Owned. | #1236 (comment) |
| Saves | Day 1 check-in after the pack works. Day 2 needs Studio API access on the dev place. | #1451 (comment) |
| Speed | The worst full-street view is 247k to 249k triangles, over the 200k budget. | #1490 (comment) |
| Small phone, Cat Index | The show-how hand is clear of the Uncommon tab. | #1375 closed |

## Not covered yet
- Cat idle poses (stretch, loaf, sleep) and the crate trot. Next Studio queue.
- The customer rework in the published game. Check it on a phone once PR 1603's switch is on in dev.
- Sound. No new sound work landed since the last check.
