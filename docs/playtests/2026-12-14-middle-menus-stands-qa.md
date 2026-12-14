# Middle menus and in-world stands QA, round 7 (2026-12-14)

Issue #3113. Same method as rounds 1 to 6 (#2714, #2943): the navigation crawler (shared folder `work/2714-ui-nav-qa/tools/`) and the UI gate in dev's switch state, plus a code read of every stand's way in. Main at 95f8185. No Studio this round. Maps and gate logs: shared folder `work/3113-menus-stands-qa/`.

## Result
Every middle menu opens, closes with its X and with a tap on the dim, and its inside buttons route to the right window at all four crawl sizes. Every town stand opens the right window. One bug found and fixed: walking off a stand's ring closed a window the player had opened again by hand (PR 3114 merged, switch `ringKeepsOwn`).

## Middle menus (crawler at 667x375, 705x338, 844x390, 1133x744)
- 32 windows, all with one X and the dim tap; same routes as round 6: Supplies to Build, Looks to Pets, Achievements to Quests, Profile to Settings, Advent to Daily, Gift to Play gifts.
- Changes since round 6, all expected: Event Booth has 17 buttons (accessory sales), Looks has one more (accessories tab), the town map's Feedback pin lost its emoji for a picture.
- The crawler counts the town map's pins as "closes": a pin redraws the map with its small card. Not a bug.

## Stands (code read of WalkUpController and each stand controller, dev switch state)
| Stand | Way in | Opens | Closes on walk-off |
|---|---|---|---|
| Codes stand (street and town) | ring; street stall hand prompt | Shop on the Codes tab (codesTabFirst) | yes |
| Travelling Stall | ring (hand prompt while no ring) | Stall card | yes |
| Feedback mailbox | ring (hand prompt while no ring) | Send feedback card, cursor once still | yes |
| Event Booth | ring; HUD bell pill | Event Booth | yes |
| Group stand | ring until the gift is claimed | Gift card | yes |
| Advent board | gold ring while the event runs | Advent card | yes |
| Street and town boards | hand prompt only | Board | no (by design) |
| Plot: gift stand, hotel desk, crate, treats board | hand prompt only | Gift, Hotel, Crate, Daily (or claims) | no (by design) |
- Prompt names match what WalkUpController turns off (CodesPrompt, StallPrompt, FeedbackPrompt), so no stand shows a floating prompt and a ring together.

## UI gate, stand windows (26 scenes, dev state)
Studio iPhone 14 749x388, console 1920x1080, a06dev and smallphonedev (local): clean. Last night's full check with the six dev sizes was green.

## Fixed
- PR 3114 (`ringKeepsOwn`): step on the Codes ring, shut the Shop, open the Shop from the HUD, step off: the Shop used to close. Now only a window the ring itself still holds open closes.

## Open
- None new. From round 5, still: the Quests first-tap drop shows only in Studio at iPhone 14 size.
