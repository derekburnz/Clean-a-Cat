---
name: gap-tidy
description: Big blank gaps on tablet and PC windows, padlock on decor for sale (issue 3895, gapTidy)
---
- From the Studio bug run of 2026-12-22 (findings 21 and 31). One off switch gapTidy, client only, needs roomFill. Not seen in Studio when written.
- Cause of the gaps: a tab window keeps its group's tallest height, and roomFill shares the spare room as wider gaps between rows. That goes against Derek's rule that rows sit close together from the top. Fix: grow the rows and tiles themselves (shared/GapTidyRules), never the gaps.
- Supplies: a UIScale per row. Profile: four across the card's real width (the group is wider than the window asks, so five small ones fitted). Spa decor: four looks as 2 x 2 wide cards, one to three drawn larger; a tab of up to four looks is drawn whole on a tab tap.
- Phones keep their layout. The padlock fix is on every screen: CosmeticsViewRules.buy(tile) says a look is for sale.
- Left: Pets cards keep an empty area under a pet with few buffs, because every tile is as tall as the pet with the most (PetsWindow, other thread). Issue 3895 stays open for it.
- Issue 4283 (Derek 2026-12-24, "white space on right side menu of supplies", PR 4323): Supplies rows used the width the window asked for, not the card's real one (its tab group's is wider). After Window.fit read w.card.Size.X.Offset. Outlines grow with a row's UIScale, so the gap must too (ROW_GAP). Gate warning `sidespace` lists a blank strip at one side; scenes SupplyWide. Pictures: work/4283-supplies-width/. Found there: issue 4320 (bomb's rarity names missing on the smallest phone; live 117 has it), fixed in PR 4331, merged 2026-12-24: for a tight pill pass Kit.chipTightWidth, never a room of 1.
- Gate: no PC size runs in dev's switch state. Add a local profile { name = 'pcdev', 1502 x 908, devState } to DEVSTATE_PROFILES in uigate-checks.mjs and take it out before the commit. For a "before" run, add the key to dev-switch-hold.txt in a copy of the repo.
