---
name: boost-buy-now
description: x2 coins HUD button ("2x money"): buy prompt at once, back after rejoin, green price tag (4135, 4181, 4212)
---
Derek calls the x2 coins offer button in the left HUD menu (and its phone tile) "2x money".

boostBuyNow (issue 4135, PR 4147)
- Derek 2026-12-23 5:51 PM ET, with pictures of the Shop info pop up and the left menu's x2 button: "clicking the 2x robux on left should just prompt you with the buy for 5 robux right away not take you to this pop up".
- Built (switch boostBuyNow, off by default, needs coinBoostButton, client only): the tap in CoinBoostController sends RequestPass(key) like the coinOffer card and busyBuy; no Shop opens. Same tap serves the phone tile (HUD/CoinTile). Rule CoinBoostViewRules.buysNow.
- Thread's reading: applies to every rung the button shows (2x, 3x, 4x). The Shop's own "i" pop ups are unchanged.

boostBack (issue 4181)
- Derek 2026-12-23 9:05 PM ET (phone, no picture): "issue - 2x money disappeared after rejoin which shouldnt happen".
- Cause: the button's 3 minute wait counted from the start of every session, so it was gone for 3 minutes after each rejoin. Not an ownership bug: PassService reads owned passes again on every join and keeps them in the save.
- Fix (client only): a tutorial mark (TutorialDone) seen in the first 60 s of the session means a returning player, wait 0 (CoinBoostViewRules.wait). New players unchanged.
- By design, not changed: an ownerTest pass (dev, group owner) is for the session only; with owner mode off the owner has no passes at all, even bought ones.

boostPrice (issue 4212)
- Derek 2026-12-23 9:33 PM ET: "make the "5 robux" for 2x easier to see the text for and notice not same as all the other menu text".
- Built (thread's pick): the price is white words on a deep green pill with an ink rim (green = Buy), no motion; priceTag in HUD/SideButtons, rule CoinBoostViewRules.tagged, gate scene BoostPriceTag. Picture: shared folder work/4212-boost-price/before-after.png.

Both 4181 and 4212 are in one PR from this thread, one switch each. Check on dev after its publish.
