---
name: looks-fill
description: Looks grid cut off with blank space under it (issue 3516, looksFill, PR 3532): cause, fix, traps
---
- Derek 2026-12-17 6:53 PM ET, PC picture of Pets > Looks: "stuff inside the looks section of menu get their bottom cutoff even if they can fit more and make you scroll make it just show more instead below and not so much blank space at bottom of menu".
- Cause: CosmeticsWindow's grid ScrollingFrame sat at scale 1 inside MoreBelow.wrap's fixed holder. Window's windowBig (stretch) and windowRoom (squeeze) only touch ScrollingFrames with Size.Y.Scale == 0, so the grid never grew into the frame tabFrame padded the card to. Any other MoreBelow.wrap caller (IndexTabs panel) has the same blind spot.
- Fix (switch looksFill): MoreBelow.wrap(..., right, keep=true) keeps the list's set height, holder AutomaticSize Y follows (menuEdgeFit leaves auto boxes alone). Grid foot padding 4 px so a full grid shows no false more-below mark (SLACK 4).
- Issue 3713 (PR 3714, 2026-12-21): worn tile's gold edge is 5 px, not 3; at smallphonedev windowRoom squeezes the list 2 px and the 4 px foot cut it (strokeclip, run order dependent). Fix: grid top padding 5 on short screens only. Changing the foot (5 or 6) or the top everywhere moves RoomFill's row spread and opens a blank band in LooksEasyOutfitsMine at ipadminidev; that scene's emptyspace also flips with scene order on main.
- Traps: holder following by a Size signal fought Window's edge walk (gate jitter). Setting Window.TALLEST_ATTR (as Build does) moved the card 22 px past the bottom on a06dev; plain windowBig growth passed everywhere. Gate scene LooksFill checks only in dev state (UIGatePin_looksFill).
