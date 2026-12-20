---
name: menu-layouts
description: Menus laid out like Derek's reference pictures (issue 3557, PR 3560): switches, picks, traps
---
- Derek 2026-12-18 2:12 PM ET: "update game menu ui designs (as in layout not theme) here are some clean designs", 5 pictures (a simulator Shop with title bar and side icons, pass cards, crate rows with x1/x3/x10 buttons, odds popout, achievement rows). Saved in shared folder work/3557-menu-layouts/ with before pictures.
- Built (PR 3560, all client only, off by default): menuFrame (UI/MenuFrame: middle title, window picture both sides, lines, inset body panel; falls back to left title + badge when the band holds a window's own piece or no room; WindowTabs row starts at title attribute HomeX), shopCards (ShopLook: phone card line beside picture, Crates tab one wide crate row with pack buttons side by side), questRows (QuestBook: framed picture, bold words, thick bar with count inside, coin chip).
- Thread's picks, not Derek's: no bottom Close button (costs ~50 px on a 338 px phone; X stays). Awards (AchievementCard) left as is: it already has pic, bar with digits, reward, green Claim. Crate odds stay as coloured % chips, not words.
- Traps: a window opened after its switch turned on gets no new fit, so MenuFrame re-places on the layer's Visible. Crest pieces are named CrestIconL/R, CrestLineL/R in the band; the panel is "Panel" in the card (ZIndex 0). Gate scenes MenuLayouts.luau.
