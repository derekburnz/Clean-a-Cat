# Monetization deep dive (issue 2350, growth, 2026-12-08)

Asked by Derek on 2026-12-08: how our Roblox store should look to earn more, whether a very cheap 2x offer gets us to the 100 highly engaged players faster, and a Top Supporters board. Labels: OFFICIAL = a Roblox page (read 2026-12-08), SEEN = a store or wiki listing of another game, CAT CAFE = Derek's own game, JUDGMENT = our call. Prices below are public store prices. No sales, revenue or ad money here (public repo).

## The answer first
1. **The cheap 2x offer will not move the 100 by itself.** It is still worth doing, as the first purchase that turns a player into a buyer.
2. **What moves the 100** is playtime in our game by age-checked 16+ players who already spend on Roblox, plus the Ads Manager goal "Qualify for Kids and Select".
3. **Our ladder has a hole at the bottom and at the top.** The cheapest pass is 50 Robux (25 on the launch sale). Cat Cafe's cheapest money pass is 5. Nothing costs more than 449.
4. **Ranked changes** are in section 4. The top three: a 10 Robux 2x Coins, a coin boost button on the HUD until bought, and the Top Supporters board with a cheap Thank You item.

## 1. The 100 highly engaged players (OFFICIAL, Kids and Select page and Ads Manager page)
- A new game shows only to age-checked players 16 and over until it gets **100 unique plays by highly engaged, age-checked 16+ players within 60 days**. It is checked every hour. Then Kids (5 to 8, Minimal or Mild) and Select (9 to 15, up to Moderate) can see it. Our label is Minimal, so both open.
- **Highly engaged** is judged from account age, **playtime in your game** and **spend anywhere on Roblox** (a minimum purchase anywhere in the last 60 days). The page says players "don't need to spend anything in your game specifically". No cutoffs are given.
- **Ads Manager** has a goal "Qualify for Kids and Select". It shows ads only to players whose sessions count, stops by itself at the threshold, and costs more per play than a Plays campaign. Roblox says many games get there without it, and to fix onboarding if there is no progress after 3 to 5 days. Progress: Creator Hub, the game, Publish Settings, Manage Audience.
- The 50,000 Robux expedited review is still a separate, refundable option.

**What this means for the cheap offer (JUDGMENT).** Most 16+ players who count already spend elsewhere, so our price does not decide whether they count. A purchase in our game is a purchase on Roblox, so in theory it could tip a 16+ player with no other spend in 60 days; Roblox does not say, and these players are few. What we control is playtime: a first session that keeps them past a few minutes. So the ordering is: Qualify campaign plus a strong first session for the 100; the cheap offer for first-time buyers.

## 2. How other games price (SEEN unless marked)
| Game | Entry items | Core | Top | Notes |
|---|---|---|---|---|
| Catch a Cat Cafe (CAT CAFE) | 2x / 3x / 4x Money 5 / 15 / 25; Potion Pack XS 10; Thank You Badge 25 (13 on sale) | Starter Bundle 99 (49 on sale), once per player; Cafe Pass 299 (149 on sale) | Royal Cat 599, King Cat Pack 999 | Featured tab first: one wide hero card, then three picks; Packs tab with real pictures and "Up to +100% money" tags; money ladder is one card showing the next step. 2x Money was the most opened buy prompt in its first days (key-stats, count only). |
| Steal a Brainrot | Shovels 29 to 49, +1 Speed 39, discounted wheel spin 49, Cash Pack 59 | Starter Pack 189, 2x Money 299, VIP 375 | Lucky blocks up to 11,992, Admin 7,999 | Wide ladder: many items under 60, a whale tail far above 1,000. Paid random items heavy (not for us). |
| Grow a Garden | Level skip 49 | Premium season pass 749 | Skip the whole ladder 1,699 | Season pass has free and paid tracks; buying late still gives every earned paid reward. |
| Adopt Me | Hotdog Stand 67 (was 95) | Houses 245 to 560 | VIP 600 (was 750), Millionaire Pack 875 | Struck old prices on most passes. |
| Pet Simulator 99 | Auto Farm 175 | Lucky 275, +15 Pets 375, VIP 400 | Huge Hunter 3,250 | No very cheap entry; convenience and capacity passes. |
| **Clean a Cat now** | Finish now 5; Crate 49; Snow globe roll 49; Golden Sponge 99 | 2x Coins 50, 3x Coins 100, Starter Pack 199, CatPass 199, Lou 249, 2nd pet slot 249, Second Builder 299 | Crates 5 for 199, rolls 10 for 449 | No pass under 50; nothing above 449; no thank you or supporter item; no spend board. |

Pattern (JUDGMENT): every successful store has (a) at least one item under about 25 Robux that almost anyone can afford, (b) a starter bundle around 100 to 200 shown once, (c) a season pass, and (d) a few big items at 500 to 1,000+ for the players who want to support the game. Big spenders are a small share of players but a large share of Robux, and they need something to buy.

## 3. Policy check (monetization-policy, roblox-policy-compliance)
- **Odds shown** before any paid random item, as percentages that add to 100, with a word; PolicyService gate per player (CrateShopService.mayBuyRandom). Nothing in section 4 adds a new random item.
- **Struck prices** only for the launch sale, with the regular price it returns to (SaleRules), end date set on launch day and never extended (Derek's call).
- **No pressure on kids** (OFFICIAL monetization page): no "GET IT NOW", no fake timers, no "only N left", no nagging after a decline. The Starter Pack countdown stays because it is per player, server owned and gone at zero.
- **Managed pricing** (OFFICIAL): new items are enrolled by default. Its price optimization runs price tests, which breaks our no split tests rule. Opt each item out of price optimization; regional pricing (30 to 100% of the price by country) is not a test and may stay on, except on the 10 Robux items, where it would round to almost nothing.
- **Top Supporters board:** ranking by Robux is common (donation boards) and allowed, but for a young audience it must never push. No pop-up when someone passes you, no "spend N more to reach #3", an opt out, names filtered by Roblox, weekly and all time.
- **Movement in the store** is fine when it shows the item (a turning pet, a shine on the hero card). Flashing prices, shaking buttons or a store that opens by itself are not.

## 4. Ranked changes
| # | Change | Why | Area | Switch |
|---|---|---|---|---|
| 1 | **2x Coins regular price 10 Robux (5 on the launch sale)**; 3x Coins 39 (19); new **4x Coins 79 (39)**, all on the existing coinLadder (one card, shows only the next step). Regional pricing off on these. | The cheap first buy Derek asked for; matches Cat Cafe's ladder. Each step is still worth it. Prices change in SaleRules and store-setup together. | design, then tools | coinLadder (exists); 4x needs its own |
| 2 | **Coin boost button on the HUD** (a picture of coins with "2x" and the price) once the tutorial ends, until bought; then it shows "3x", then "4x", then hides. Tap opens the Shop on that card. Never opens anything by itself. | Derek's "shown on screen until bought". Seen in Cat Cafe and most simulators. | ui | new |
| 3 | **Top Supporters board** (issue 2351) plus a **Thank You item** at 25 Robux (13 on the launch sale): a gold heart on the player's spa sign and a chat tag, can be bought again, each buy adds to the board. | Gives fans a cheap way to support and a reason to be on the board. Cat Cafe sells a Thank You Badge. | gameplay | topSupporters (planned) |
| 4 | **Starter Pack contents:** swap its 2x Coins for 3x Coins (or, when 3x is owned, a fixed set of supplies, as Cat Cafe does). Keep 199, once per player, countdown per player, struck total from its parts. | At 10 Robux the 2x pass would make the pack look weak. | design | starterPack (exists) |
| 5 | **Store motion** in the Shop rebuild (issue 2335): pets turn slowly in their card pictures (ViewportFrame), one soft shine across the Featured hero card every few seconds, the price button on the hero card only grows and shrinks gently, packs show a real scene picture. All off with reduced motion and on low graphics. | Derek: "use some movement in the store sections to help show and sell". Movement shows the item; it does not hurry anyone. | ui (and motion-fx) | with 2335's switch |
| 6 | **Featured order:** Starter Pack (while it lasts), then the next coin step, then CatPass, then the Thank You item, then the two best passes not owned. Value tags state real numbers ("+100% coins"), never "best deal". | Cat Cafe's Featured order, our items. | ui | with 2335 |
| 7 | **A top shelf, after launch:** one or two looks-only spa or pet packs at 399 to 799 (themes like Cat Cafe's Stylish and Winter packs). Looks only, since paid cosmetics give no luck (Derek, 2026-12-08). | Nothing above 449 today; supporters need something to buy. | design, then model | new |
| 8 | **Opt out of price optimization** on every pass and product in Creator Hub (Derek's account); keep regional pricing except the 10 Robux items. | Price tests are split tests. | Derek | none |
| 9 | **Qualify for Kids and Select campaign** stays the plan (launch-plan.md) and Manage Audience is read daily until it qualifies. | The real lever for the 100. | growth (Derek runs ads) | none |

Not recommended: selling coins directly for Robux (Clean a Cat sells supplies for coins only; keeps the economy honest), more paid random items before the 100 is reached, or a store pop-up on join.

## Sources
- OFFICIAL: [Roblox Kids and Select](https://create.roblox.com/docs/production/publishing/kids-and-select), [Ads Manager](https://create.roblox.com/docs/production/promotion/ads-manager), [Monetization](https://create.roblox.com/docs/production/monetization), [Managed pricing](https://create.roblox.com/docs/production/monetization/managed-pricing), read 2026-12-08.
- SEEN: [Steal a Brainrot prices (BuffGet, 2026-11)](https://buffget.com/news/steal-a-brainrot-game-pass-prices-robux-2026), [Grow a Garden season pass (Sportskeeda)](https://www.sportskeeda.com/roblox-news/grow-garden-season-1-pass-all-tier-rewards-premium-price), [Adopt Me passes (Sportskeeda)](https://www.sportskeeda.com/roblox-news/exploring-gamepasses-roblox-adopt-me), [Pet Simulator 99 passes (wiki)](https://pet-simulator.fandom.com/wiki/Gamepasses_(Pet_Simulator_99)). Store prices change; read again before copying any.
- CAT CAFE: derekburnz/Cat-Cafe `docs/growth/store-skus.md`, `docs/growth/key-stats.md`, Derek's screenshots 2026-12-08 (Featured, Packs, leaderboards).
- Ours: `games/clean-a-cat/src/shared/SaleRules.luau`, `Passes.luau`, `StarterRules.luau`, `StoreTabRules.luau`; `docs/growth/launch-plan.md`, `docs/growth/shop-layout-research.md`.
