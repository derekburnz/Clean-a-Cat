# CatPass research (issue 1883)

Growth-Agent, 2026-12-06. For Design-Agent's spec. Sources are at the end; prices and tiers are as the pages reported them, so recheck before quoting.

## What other Roblox games do

| Game | Tracks | Paid price | Length | How you level | Skips | Random rewards |
|---|---|---|---|---|---|---|
| Grow a Garden, Season 1 | Free and Premium, 50 levels, both level together | 749 Robux. Buying late still grants every premium reward already passed | One season (ended 2025-11-01) | 6 daily quests, 250 XP each (1,500 a day) | Yes: 49 Robux a level, 1,699 for all | Eggs and crates on both tracks |
| Pet Simulator 99, Season Pass | Free track only (as reported) | none | One reward page a week | Only from pass quests: daily ones worth 550 tokens, repeatable ones capped at 10 clears | None | The weekly Huge pet is fixed, not random |
| Dress to Impress | No season pass. VIP pass, monthly or permanent | about 300 a month or 800 to own | Monthly option | n/a | n/a | n/a |
| Roblox's own guidance (Monetization foundations) | Free and premium. Premium is a superset of free | No price guidance | "Manageable timeframes"; state exactly how much time is left | Quests tied to the core loop; show the points each level needs | not covered | not covered |

Roblox publishes no season pass prices or conversion rates. One studio write-up suggests starting at 99 Robux, with 39 as an entry option, and adding higher tiers only after your own data shows repeat buyers.

## What fits Clean a Cat (recommendation)

1. **Free track first, as 1883 says.** The paid track is Derek's call. When it comes, make it a superset of the free track: the same levels with an extra reward on each, never a separate ladder that a free player can't climb.
2. **Points come from things the game already has.** Use guide goals, the daily three quests and the weekly quests, plus a small amount per wash. Give a daily points cap so a kid finishes by playing a little each day, not by grinding.
3. **Length: about 4 weeks and 30 levels.** Tune it so a player who plays on 20 of the 30 days reaches the last level, so missing a few days still leaves time. Show the days left as a plain number with a calendar picture, with no ticking clock or hurry words. Unclaimed rewards are given automatically when a season ends, so nothing is lost.
4. **Rewards that matter late:** pet outfits, spa themes, Cute and Rare crates on the free track, and a named pet on the last level. Fixed rewards are better than random ones.
5. **If a paid track is added:**
   - **Product type:** sell it as one developer product per season, saved on the player. A game pass can't be deleted and can't be bought again next season.
   - **Price:** start at 199 Robux. That is well under Grow a Garden's 749 and fits our pass prices; try 99 only if the data shows few buyers.
   - **Buying late:** buying partway through gives every paid reward already passed, as Grow a Garden does.
   - **Skips:** no Robux level skips at launch. Paying to skip a timer pushes young players to spend, so it stays off unless Derek asks for it.
6. **Policy:**
   - A crate or egg on a track that Robux unlocks counts as a paid random item, because it is bought indirectly with Robux. Its odds must show before the track is bought, and the track must pass the PolicyService gate (`ArePaidRandomItemsRestricted`; see `CrateShopService.readPolicy` and `monetization-policy`).
   - Simplest: random crates go on the free track only, and the paid track gives fixed items (outfits, themes, a named pet).
   - No trading of anything from it while `IsPaidItemTradingAllowed` is false. The maturity questionnaire changes only if a new paid random item is added.
7. **For kids:** every level shows its reward as a picture, and a full bar means "tap Claim". No pop-up opens by itself, and the paid track is shown once, quietly, beside the free one with a picture of what it adds.
8. **Timing:** Season 1 should have a plain theme, not a holiday one. No event work happens before launch, so a Christmas season waits. It ships behind its own switch, off by default (rule 16).

## Sources
- [Grow a Garden Season 1 Pass (Sportskeeda)](https://www.sportskeeda.com/roblox-news/grow-garden-season-1-pass-all-tier-rewards-premium-price)
- [Pet Simulator 99 Season Pass guide (U7BUY)](https://www.u7buy.com/blog/pet-simulator-99-season-pass-guide/)
- [Dress to Impress pass guide (Gameranx)](https://gameranx.com/updates/id/539466/article/roblox-dress-to-impress-pass-guide/)
- [Monetization foundations (Roblox Creator Hub)](https://create.roblox.com/docs/en-us/production/game-design/monetization-foundations)
- [Paid random items (Roblox Creator Hub)](https://create.roblox.com/docs/production/monetization/paid-random-items.md)
- [Season pass pricing (Zehn Studio)](https://zehn-studio26.com/news/season-pass-pricing/)
