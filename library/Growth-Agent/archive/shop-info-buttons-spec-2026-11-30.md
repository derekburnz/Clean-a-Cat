# Shop: clearer cards and info buttons (Growth-Agent, 2026-11-30 ET, issue 1255)

Derek's ask: make the shop better; make the Golden Sponge more appealing and clear; explain the 2nd pet slot ("for you and your helpers"); info buttons wherever a product needs more than one line. The deep dive on monetization is monetization-research-2026-11-27.md (same folder). This file holds the addendum from it and the build spec. It has prices only for the Growth and Design threads; never copy it into a public repo.

## Addendum to the deep dive: what to do with it in the shop (JUDGMENT from the 2026-11-27 research, SEEN and OFFICIAL as labelled there)
1. Say the benefit in the player's own terms, with a number, on the card: "+20% coins on every hand wash" beats "the best sponge". The picture sells the look, the line sells the number.
2. Explain who gets what when it is not obvious: the 2nd pet slot is for the player and for every helper, so the card says so and the info card shows it with the count (you plus each hired helper).
3. Stacking said plainly: Golden Sponge stacks with 2x coins (2.4 times) and with 3x coins (3.6 times). A buyer of 2x who sees "stacks with your 2x" has a reason to buy the next one. It must be true in code (Passes.SPONGE_TIMES 1.2 multiplied in the pay): checked 2026-11-30.
4. An "i" opens detail, a tap on the card or Buy still goes straight to Roblox's own purchase prompt with its price. The i never buys. Same pattern as the Starter Pack's i.
5. Kid-safe and policy: no countdowns, no "best value", no "hurry", no "free". Crates keep the Chances button in words before Buy (odds always shown). A paid random item path is untouched by this work.
6. Not now: bundles of passes at a discount (a true saving needs the real sum shown; the Starter Pack already does that), gifting, boosts that time out.

## Card words (the one line on the card; phone width, about 25 characters)
- Golden Sponge: "+20% coins, gold bubbles"
- 2nd pet slot: "2nd pet for you & helpers"
- Second Builder: "Build 2 things at once" (unchanged in meaning)
- Extra Worker: "A third helper" (unchanged)

## Info card (opens from a round "i" in the card's top right corner)
Title = the product name. At most three short lines, then a Close button. No price on it (the card has it), no Buy button on it.
- Golden Sponge: "Gold bubbles every time you scrub." / "+20% coins on every cat you wash by hand." / "Stacks with 2x and 3x coins. Helpers' pay is not changed."
- 2nd pet slot: "Your pet gets a second pet beside it." / "Every helper you hire gets a second pet too." / "Pets keep helping while you play."  (check wording against PetService before building: confirm that helpers' slots really exist in code)
- Second Builder: "Build a tub or station and a room at the same time." / "Your builds finish in parallel, not one after another."
- Extra Worker: "A third helper with his own wash stand." / "He washes cats for you and pays you coins."
- Crates already show Chances: no change.

## Build notes for the engineer or Design
- Switch `shopInfo`, off by default, needs shopRevamp. Dev on after publish; live on Derek's word.
- The i has a 46 real px tap area and Says attribute "Golden Sponge: what it does" for the UI gate. ShortText must not drop the info lines (they are the explanation).
- Card line words live in ShopViewRules.LINE (copy only, in a PR of its own); info lines in a new pure table with a spec (ShopViewRules.INFO[key] = { title, lines }).
- Check the UI gate at all sizes: a three-line info card on the small phone must fit above the bottom edge.
