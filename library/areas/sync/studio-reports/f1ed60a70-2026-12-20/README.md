# Studio check of the Winter Bells and Snow Globe work (2026-12-20)

## Setup
- Place: a local Rojo build of main at f1ed60a70, never saved or published. Studio closed after the run.
- Switches and seeds as in `../5e0db1ca9-2026-12-20/README.md`, plus 3,000 bells. Read in play: eventClear, globeOpen, christmasEvent, eventBooth on.
- Desktop, play area 1502x812. Walked to the Event Booth ring with qaWalk (path, 27 s, no stuck). Mouse clicks only.

## Results
| Item | Result | Numbers | Picture |
|---|---|---|---|
| Winter Bells menu, PR 3613 (eventClear) | Pass | "Event ends Jan 3" top left, bells chip "3,000" top right. Three cards: Snow Globe first and tallest with a green Open, Daily gift "50 free bells, every day" with Take 50, Snow Crate "A pet! 12% Epic or better, 0 of 4 bought this event" with Odds and a 500 bell price. No Advent button. | winter-bells-booth |
| Snow Globe window, PR 3613 | Pass | Chances as words (Rare 75%, Epic 20%, Legendary 5%) with a worded Odds button, bells top right, x1 100 / x5 475 / x10 900 with no empty Robux space, "Legendary sure in 20 rolls 0/20", Shard shop card with "You have 0". First tap turns the price into a green "Roll?". | snow-globe-window, snow-globe-roll-confirm |
| Odds page, PR 3613 | Pass | Green Back in words, "Item chances on a normal roll", one card per rarity with its colour as the head, six Rare items at 12.5% each in dark ink. | snow-globe-odds |
| Globe opening, PR 3617 (globeOpen) | Pass | x5 roll: globe shakes on a lilac glow with Skip, then "You got" summary of 5 items with rarity rims, 4 "New!" and one "+10" shard, "4 new, +10 shards", OK. x1 roll through the window's two taps: single card, Lit tree, 4 stars, "Spa look" with its picture, Epic pill, New!, OK. Bells went 3,000 to 2,525 to 2,425. | globe-open-shake, globe-open-summary-x5, globe-open-item-epic |

## Notes
1. The Epic colour differs between screens: the chance chip "Epic 20%" and the odds page's Epic head are pink, while the opening's Epic pill and the pets window's Epic circles (epicLilac) are lilac.
2. Rolling needs both taps within 4 s. My first try took longer between taps, so the price kept turning back into "Roll?". That is by design, not a fault; it went through at once with quick taps.
3. Console: no game errors (only the local DataStore lines, and asset 203785492 "Asset type does not match" three times on load, as before).
