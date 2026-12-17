---
name: text-size-and-ink
description: Player text size, TextInk outlines and letter holes: switches, traps, open checks
---
- Issues 2980, 2982 (2026-12-13): switch textSizeFit. Comfort.textScale() reads GuiService.PreferredTextSize (1, 1.15, 1.3, 1.5: the UI gate shim's guess; Roblox does not publish them, Derek's Studio check at Largest still wanted). Kit.drawnSize/textGrow/pillText/keepText size pills from it.
- Trap: Kit.outlined adds a UITextSizeConstraint MinTextSize 19, and the gate draws fixed-size text at that floor, so a caption of TextSize 15 draws at 19. TextInk now measures drawn size (constraint and text scale) with textSizeFit; TV and laptop HUD captions were the 2980 failures.
- Local gate profiles for this work (not in CI): consoledev, laptopdev, comfortlargedev (Large), comfortdev and comfortsedev (Largest) in DEVSTATE_PROFILES. Largest went from about 250 findings to a handful; Large and console clean.
- Issue 2991 (Derek 2026-12-12 via coordinator: letter holes like the top of A show through on a lot of game text): switch inkWorld. TextInk also follows BillboardGui and SurfaceGui text under Workspace and turns old TextStroke into a UIStroke, so textInk and inkPlugs reach world signs. Before it, only PlayerGui UIStroke text was inked.
- Issue 3028 (PR 3030) traps: with textSizeFit, Kit.chipWidth(rarity, room) returns room when it is short, so chipWidth(x, 0) is 0; use Kit.chipTightWidth for "does a pill fit". With inkWorld, a label whose old TextStroke was converted keeps its UIStroke when code later writes TextStrokeTransparency 1 (no change fires): give switching outlines their own UIStroke and toggle Enabled. Local prepush --full took about 2 h on 4 cores (18 sizes).
- Issue 3056 (PR 3066): Kit.fitWide(text, size, room) caps one line of words to a width (pills, fixed boxes, a row that cannot grow). Used on Starter buy row, Check-in Today pill and Claim, CatPass points, level and days. Local profile comfortsedev scenes run in about 35 s.
- Issue 3120 (PR 3122): recap strip fitStrip squeezes gaps, Next cat padding and the short-screen shift before scaling (scale floored at 44 px tap). Local profile smallcomfortdev (667x375 Largest dev) is not gated; a full single-profile gate run takes about 13 min.
- The devforum (devforum.roblox.com) redirected to maintenance on 2026-12-13; research there failed.
