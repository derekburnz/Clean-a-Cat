# Every Pass: one pass that gives all passes, now and later

Issue 2475, switch `allPasses` (off). Derek, 2026-12-09: "a pass that gives all present and future passes in one purchase and can show the value saved". Rules in `games/clean-a-cat/src/shared/AllPassesRules.luau`, ownership in `server/Services/PassService.luau`, card mockup `assets/clean-a-cat/ui/screens/all-passes-card.html`.

## What it is
One Roblox game pass, "Every Pass". Owning it counts as owning every game pass in `shared/Passes` that is made on that experience. A pass added to `Passes.KEYS` later is covered the moment its id is made: no rejoin, nothing to claim, no change to this pass.

Included: 2x, 3x and 4x Coins (it pays 4x once 4x is made; the rungs never stack), Second Builder, Golden Sponge, Extra Worker, 2nd pet slot, and every new game pass. With switches `builderGone` and `buildInstant` (issue 4735) the Second Builder is out of the list, the pictures and the saving: 772 one by one at regular prices, saves 373.

Not included, and the card says "every pass", never "everything": developer products (Starter Pack, CatPass paid track, crates, finish now, Thank You, supplies) and anything bought with Robux more than once. A future paid pass that should not be in it would break the promise, so the rule is: every new game pass joins it. Anything that must stay out is made a developer product instead.

## Price
Recommend **599 Robux**.

| Passes made | One by one | Every Pass 599 saves |
|---|---|---|
| Live today (2x 10, 3x 39, Second Builder 299, Golden Sponge 99, Extra Worker 249, 2nd pet slot 249) | 945 | 346 (36%) |
| With 4x Coins (79) made | 1,024 | 425 (41%) |

Why 599: it sits under the two big passes together (Second Builder plus Extra Worker is 548, plus the sponge is 647), so a player who wants two or three big passes finds it the better buy, and it is still over half the full total, so single passes keep selling. It clears the Starter Pack (299) by a wide step, so the pack stays the first buy. Each future pass makes it a better deal for existing owners and new buyers. Derek sets the real price in Creator Hub; the card reads it back from Roblox, so any price he picks shows correctly.

## The saving shown is honest
- "One by one" is the sum of Roblox's own current prices of the passes this player does not own yet and could buy one by one today (a coin rung counts only while its ladder switch sells it). Never the design's numbers, never a made up "was" price. While the launch sale is on, each pass counts at its regular price (SaleRules.REGULAR_PASSES, the price it goes back to after the sale) and the info card behind the "i" says so (issue 2858, Derek 2026-12-10: "show the offsale total savings for the every pass"). The tag itself is only "Save 373 (45%)": with "vs regular prices" after it, it was cut off on phones and computers (issue 4615).
- The saving is that sum minus Every Pass's price, in Robux and percent, percent rounded down.
- When it saves nothing for this player (they own most passes already) the card is not drawn and the server refuses the prompt. Ownership changes the number, so a player who owns 2x Coins and Second Builder sees 636 one by one and saves 37.
- A price Roblox has not given yet hides the card: no guessed number.
- No clock, no "limited", no "hurry". Roblox's own prompt shows the real price before any Robux move.
- Risk: Roblox can apply its own discounts on in-game items for some players; the prompt always shows what they pay. Recheck the card's words if Roblox discounts game passes.

## How future passes are granted (server)
- `PassService.owns(player, key)` is true when the player holds `key`, or holds `AllPasses` and `key` is a made pass. Every feature already reads `owns`, so nothing else changes.
- On buying it, `PassService.changed` fires for each pass it adds (Extra Worker gets hired at once, builders and pet slots open).
- On join the server asks Roblox about `AllPasses` like any pass and keeps it in `save.passes.AllPasses`.
- A pass made later: its id lands in `Passes.IDS_BY_GAME`, the next server's `owns` covers it. No migration.
- The switch `allPasses` only opens the sale. An owner keeps every pass with it off; only the `passes` switch takes passes away (the existing rollback).
- Old servers do not know `AllPasses`: an owner there has only the passes they bought singly. The sale does not wait for those servers to empty: it opens only on servers with this code, and the owner has every pass on the next one they join.

## The card
Mockup states new, some, yours (`all-passes-card.html`). One wide card, read from pictures: the pictures of every pass it gives in a row, owned ones greyed with a tick, then a dashed sparkle "+" tile for "every new pass". Right side: the one by one total struck through, the green price button, a yellow "Save 346 (36%)" tag. Bought: "Yours" and every picture ticked.

Where: top of the Passes tab; on Featured right after the Starter Pack while it saves Robux. Built in a follow-up ui issue after issue 2473 (Featured rework) merges, since that thread owns `StoreTabRules.luau`. The Roblox pass picture (512 x 512, the pass pictures in a fan with a crown) is a follow-up store-art issue made with the Blender package and checked by the image gate.

## Derek does
1. Make the pass "Every Pass" on the live and dev experiences in Creator Hub at the price he picks (599 recommended), with its picture once made.
2. Give the ids to a thread to fill `AllPassesRules.IDS_BY_GAME`.
3. Say when the sale may go on live after seeing the card on dev.
