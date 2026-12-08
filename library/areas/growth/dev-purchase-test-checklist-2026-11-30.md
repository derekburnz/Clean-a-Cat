# Dev-place purchase test checklist (Growth-Agent, 2026-11-30 ET, for issue 1236)

Why: a local place has GameId 0, so Buy opens no prompt and the Starter Pack, passes and crates cannot be tested there. This list is for a Studio session on the published dev place (Clean-a-Cat-Dev, universe 10778775478) with Studio test purchases (a test purchase takes no real Robux), or a Team Test on dev. Never on live. It holds no prices; the shop shows them.

Rule 9 reminder: a paid random item must show its odds in words before Buy. Rule 10: nothing says hurry, no countdown that restarts, no purchase from a stray tap.

## Before you start
1. Open dev in Studio, File, Game Settings is not needed. Join with Play (not Run) so purchases work.
2. In dev the switches shopRevamp, shopInfo, starterCard, adJumpClear and adInfoClear should be on (Gameplay-Engineer keeps them; check the flag log). crateShop is off on dev: turn it on only for step 6, then off again.

## Steps (tick each, note what you saw)
1. Shop opens from its HUD button. Five cards (or four plus the ladder card). Each shows its price in "N Robux" words.
2. Tap the round i on Golden Sponge, 2nd pet slot, Second Builder and Extra Worker: a small card opens with no price and no Buy; Close shuts it. The i never buys.
3. Tap Buy on Golden Sponge: Roblox's own prompt opens with the right name and price. Cancel. Nothing is granted, no error in the Output window.
4. Buy it with a test purchase. The card now says Owned, the +20% shows on the next hand wash, and leaving and rejoining keeps it.
5. Repeat 3 and 4 for 2nd pet slot: the player and every hired helper gets a second pet slot.
6. Starter Pack: tap the ad's i (breakdown opens, no prompt), then tap the card (prompt opens). On a phone-size window the ad never sits over the jump button, and "SAVE 66%" reads in full. Test purchase: each part is granted once; the ad is gone after.
7. crateShop on (temporary): the crate card shows its Chances in words before Buy; the odds add to 100 percent; one test purchase gives a pet that shows in Pets. crateShop back off.
8. Leave and rejoin after each purchase: everything kept, nothing granted twice.

## Report
Post the result on issue 1236 (pass or the exact step that failed and the Output error). Do not paste user ids or sales numbers into the repo.
