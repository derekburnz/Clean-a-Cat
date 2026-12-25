---
name: short-every
description: Red can't-afford prices in Spa decor and Supplies, refusals over the window (4017)
---
- Derek 2026-12-22: "purchasing wallpaper doesnt work", then "i dont have enough money swhould show red", then "can buy wall decor when you can afford". So the buy worked; the refusal was invisible.
- Cause: Spa decor > Shop prices were always green, and toasts have ZIndex 1 while window layers have 10, so "Not enough coins" was drawn behind the open window. Any refusal in any window had this.
- Built (switch shortEvery, needs shortRed, client only): UI/ShortLook.every() and words(); warning toasts at ZIndex 40 (ToastCard.OVER_WINDOW), news stays behind; coin chip on Spa decor; Supplies red when short, cream when the shelf is full.
- Every coin, bell and shard buy button was checked: Build, tools, bows, tub looks, Helpers, Market, Event Booth, Snow Crate and Snow Globe were already red. A new buy button must use ShortLook from the start.
- Traps: a gray card under the mouse is the engine's AutoButtonColor hover, not a disabled state. The coin chip beside a window's X is decided by two tables in UI/Window.luau (COIN_SPEND and SPEND). Dark ink words on the red read badly: use ShortLook.words. A line in dev-switch-hold.txt needs its `#` reason or it is ignored.
- Not seen in Studio when written.
- Issue 4109 (PR 4123, 2026-12-23, no switch): Studio after the live push showed affordable Supplies prices as dark blobs. Cause: the window draws before coins arrive (red first), ShortLook.words destroyed its RedEdge stroke on the way back to ink and the inkPlugs copies stayed behind the words in the same ink. Fix: RedEdge is kept and toggled with Enabled, and TextInk removes plugs when the last UIStroke leaves its words (ChildRemoved). Trap: the cloud gate's pictures do not draw plugs, so a scene must read plug colours (uigate-scenes/SupplyPriceInk.luau); a stroke's own Parent signal is not sure to fire on Destroy. Not seen in Studio with the fix when written.
