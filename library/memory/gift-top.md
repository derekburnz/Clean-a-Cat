---
name: gift-top
description: Play gifts top strip as the next gift's card (issue 3528, giftTop, PR 3540)
---
- Derek 2026-12-17 7:03 PM ET: "the top timer/next reward showing/claim of the play gifts menu could use a little improvement".
- Issue 3528, switch giftTop (needs giftBoard), PR 3540. Strip = next gift's card: tile with picture and what it gives (left), caption plus big countdown over a thicker bar with time played (middle), one Claim at the right: gray frame with a clock while counting, green Claim (oldest gift) or Claim all with count when ready, gone when all taken. Rules in shared/PlayGiftTopRules; drawn in UI/PlayGiftBoard (buildTop, drawTop), built lazily so off costs nothing.
- Traps: on phones the 44 px tap makes the strip about 94 design px anyway, so short and tiny sizes keep big words. Roblox grows words by the player's text size even with textSizeFit off (Comfort.textScale returns 1 then): measure from GuiService.PreferredTextSize yourself. At Largest text the caption is dropped so the countdown fits. Kit.shrinkToFit leaves TextScaled on; set it false again when room returns.
- Gate: scene GiftTop, all 18 gated sizes passed. Pictures: shared folder work/3528-gift-top/.
