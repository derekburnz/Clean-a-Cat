# Late upgrades pay what their cards say

Issue 2969 (gameplay QA pass, issue 2941). Design note; the build is gameplay issue 2975. Numbers read from `CatalogueRules.luau`, `ToolRules.luau`, `BuildRules.luau` and `tuning.md` section 3 on 2026-12-13.

## What is wrong today
- **Coin perks** (tub looks "+10% to +30% coins", the Grooming Room, the Winter Bells wash coins buffs) multiply `pay.coins` in `SpaService`, which is the rarity's flat base only (Common 10, Rare 25). The grade, early pick and dirt lines come after, unboosted. "+30% coins" is about +12% of a typical wash; Marble to Gold Tubs (40,000 coins) adds about 1.5 coins a wash.
- **Tip perks** (Counter, decor, waiting seats) multiply only the tip (Common 2 to Epic 8) and round. Counter3 (+30%) to Counter4 (+40%) changes 2 x 1.3 = 2.6 to 2 x 1.4 = 2.8: both round to 3, so 0 coins more. Counter4 adds no counter place either (`BENCH_MAX` 6 is reached at Counter3).
- `tuning.md` says Sponge L2 45 coins; the code sells Bubble Soap at 30.
- `tuning.md` says the Nail Clipper shows from 15 spa stars; the code has no gate.
- With `washPace` off, the Super Brush (600, 1.7 strokes) rounds to the Pro Brush's 2 strokes.
- `starterSlow`'s go-live needs say only `washPace`, but the slow brush and sponge are lifted only by tools that need `toolsBoard` and `toolLevels` or `proBrush`.

## The calls (Design, 2026-12-13)
Never cut a reward players already get; make the card true by paying, not by rewording.

1. **Coin boost on the whole wash line** (switch `boostWholeWash`). The coin boost (catalogue pay plus Winter Bells wash coins, as today) multiplies base + grade (`speed`) + early + dirt, then rounds once. The bow, tip, tub bonus, supplies, day event and friend bonus are not boosted (they have their own perks). Same sum, same cap; hand washes only, as today.
   - Common, 3 star, early, dirty wash at Gold Tubs (+30%): today base 10 to 13, about +3. With the switch: the whole line (about 25) to about 33, +8. The card's "+30% coins" is then true of the wash pay line on the recap.
2. **A floor on build tip perks** (switch `tipFloor`). The tip from the Build catalogue's perks (Counter, decor, waiting seats, towel rack: `BuildRules.cataloguePerks`) is at least 1 coin for each full 10% of that perk: `extra = max(round(tip x boost), floor(boost x 10))`. Pet, pass and Index tip boosts keep today's rule. Every Counter step is then a real coin: Counter1 to Counter4 (big steps, +10% to +40%) give at least +1, +2, +3, +4 coins a cat.
   - Counter4 keeps no new counter place: six waiting cats already fill a phone screen. Its card says "+40% tips", which the floor makes worth +1 coin a cat over Counter3.
3. **Sponge L2 is 30 coins**, as the code sells it. `tuning.md` changes, not the code: a lower price players already see stays.
4. **No star gate on the Clipper.** Claws are in every wash now and the Pro Clipper's 400 coins already places it after the first tools. `tuning.md` drops "shown from 15 spa stars".
5. **The Super Brush needs `washPace`.** With `washPace` off it is not sold (its row hides, as with `toolLevels` off). An owner keeps it. No new switch: `washPace` is the gate.
6. **`starterSlow` needs** `washPace`, `toolsBoard`, and `toolLevels` or `proBrush` (go-live line `docs/growth/go-live/starterSlow.md`).

## Economy check
A fully built late player (Gold Tubs, Counter4, decor and seats at the 0.75 cap) earns about +5 more coins a cat from call 1 and about +5 from call 2 on a Common (about 30 a customer on average today, `tuning.md` economy check), so about +30% late in the game, where the 40,000 coin builds sit. Early pay is unchanged: nobody has these builds in the first sessions. Read the dev coin rate a day after either switch goes on; if late pay runs too fast, raise the late build prices, never the perk.

## Tests the build needs
- `boostWholeWash` off: today's numbers; on: the boost covers base, speed, early and dirt and nothing else, rounded once.
- `tipFloor` on: Counter3 and Counter4 on a Common give different tips; a boost under 10% has no floor; pet boosts unchanged.
- Super Brush hidden with `washPace` off, still owned when owned.
