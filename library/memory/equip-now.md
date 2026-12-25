---
name: equip-now
description: Equip now button on a new look's pop up (issue 4186, switch equipNow): design, picks, traps
---
Derek, 2026-12-23 9:10 PM ET: "issue - when getting decor/cosmetics for first time give an equip now button that equips it and closes the pop up".

- Built (switch equipNow, off, client only, no new remote or save field): shared/EquipNowRules, UI/EquipNow, the button in UI/RewardPop (over "Tap to close", never on the pet card) and UI/GlobeOpen (right of OK on the last screen). CosmeticsController feeds EquipNow each PassWear state and sends the taps through RequestPassWear.
- A look is "new" when the wear state lists it as owned and the state before did not (so a duplicate never counts). Notices do not name the look reliably, so the button goes on the prize pop up that shows within 6 s of the new look (or one up to 2 s old when the look lands after it, as a pack's looks do), and in the Snow Globe on that roll's own new items.
- Thread's picks, not Derek's words: no button when the look went on by itself (its slot was empty, PassWearRules.putOn); one tap puts on one look per slot, newest wins; on a controller A equips and B closes; decor that is built (Decor Crate pieces, builds) stands at once so it gets no button; sign trims (SignDecor) are not covered.
- Not covered: a look got with no prize pop up at all (none raised on purpose, Derek dislikes extra pop ups); the Winter Bells shop tiles.
- Traps: stay off UI/init.luau (near 200 locals, a WIDE change for prepush --screens); a closure that reads a local declared later compiles as a global and only luau-lsp catches it (the gate pose never calls close).
