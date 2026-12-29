# How the game sells, and what to change (2026-12-29)

Issue 5138. Derek: "the monetization in the game needs to be better formatted on how we try to sell it". This page adds to `monetization-deep-dive.md` (Dec 8). Words only: our own numbers are never in the repo.

Marks: **OFFICIAL** Roblox's own guide. **SEEN** read by us on live or on another game's page. **DEV** what other developers say. **JUDGMENT** our own call.

## Are purchases counted?
Yes. Roblox's own books and our events agree: both have a sale in the last 27 days, and both have none in the last day (SEEN, `health.yml` with `sales`, live, Dec 29). Who bought is not known, so it may be one of our own accounts. The gap is in selling, not in counting.

## Where players stop (SEEN, live, 27 days)
- About half of new players are still there at three minutes, which is when the 2x coins button can first show.
- Only some new players ever see the Starter Pack: it waits for an answer to the group gift, with no time limit.
- A few of those who see the pack open it, most who read it reach the prompt and hardly any buy.
- Most Shop visits end with no tap on an item.
- The CatPass prompt opens the most and closes the most, and 2x coins is only fifth.
- Prompts were few and `purchase_step` stopped arriving around Dec 24, so the order of items is partly chance.
- Most players are not active spenders on Roblox, so even a good shop sells to few of them.

## What works elsewhere
- **Offer the starter pack within the first few minutes.** OFFICIAL: [monetization foundations](https://create.roblox.com/docs/production/game-design/monetization-foundations)
- **The right item at the right time:** sell where the player feels the need. OFFICIAL: [contextual purchases](https://create.roblox.com/docs/production/game-design/contextual-purchases)
- **Read the price on the player's own device,** since the region and Roblox Plus can lower it. OFFICIAL: [regional pricing](https://create.roblox.com/docs/production/monetization/regional-pricing)
- **A discount offered for a very short time puts unfair pressure on people.** OFFICIAL: same foundations page. Our 20 minute clock is true and never restarts, and it stays because Derek chose it. It is still a risk to know about.
- **99 Robux is the most common pass price,** then 49 and 199. DEV: [ROLearn, 2,722 games](https://rolearn.dev/insights/gamepass-pricing-ladder/)
- **On a normal day a little over one in a hundred Roblox players pays.** DEV: [ROLearn, from Roblox's yearly report](https://rolearn.dev/guidance/monetization-fundamentals/)
- **2x money and a cheap one time starter bundle sit side by side in the big games.** SEEN: [Steal An Egg](https://stealaneggindex.com/shop) sells 2x money at 299 and its bundle at 149, [Throw Food For Animals](https://www.obbydesk.com/blog/throw-food-for-animals-guide) sells 2x cash at 99 and packs from 2 Robux.
- **Say what is in the pack.** DEV: [low conversion thread](https://devforum.roblox.com/t/extremely-low-player-converison-rate-on-my-game/3936451)

## The changes, best first (JUDGMENT)
| # | Change | Issue | Why | What we expect |
|---|---|---|---|---|
| 1 | 2x coins on the wash recap and when short of coins | 5142 | Nothing is offered at the moment it helps | The biggest rise in 2x prompts, and the best chance of first sales |
| 2 | The pack starts when the group gift is ignored | 5143 | Players who ignore the gift never see the pack | Clearly more players see the pack |
| 3 | The 2x button comes sooner | 5144 | About half are gone before it shows | More players see our cheapest offer, a small rise in sales |
| 4 | 2x coins on top of the Shop, plain benefits | 5145 | Most visits end with no tap | More taps on an item, fewer closed CatPass prompts |
| 5 | Each player's own price | 5146 | Some see a higher price than they pay | A small rise, in cheaper countries first |
| 6 | The sale ends on Jan 3 as promised | 5147 | A shown end date must be true | No rise: it keeps us honest and may cost sales, as prices go up |

The size and the place of the Starter Pack and the 2x price are issue 5134.

## What we do not expect
None of this makes many sales while most players leave within minutes. Keeping new players is the bigger lever (issues 5111 and 5112).

## How to tell if it worked
Run `health.yml` with `sales` a week after each switch goes on in live and compare the words with this page. We run no A/B tests.
- 1 and 3: 2x coins moves up in "Opened most for".
- 2: "Saw the Starter Pack" goes from "some" to "about half" or better.
- 4: `shop_v2` goes from "some" to "about half" for a tap.
- All: fewer prompts are closed again.

## Left alone on purpose
- No window that opens by itself, no hurry words, no second ask after a closed prompt.
- No new random items.
- No price change: prices are Derek's. If the first buys do not come after 1 to 4, a cheaper Starter Pack is the next thing to put to Derek.
