---
name: pass-steady
description: CatPass shake and late pictures from the Shop (issue 3762, passSteady) and hammer decor tiles (passPageOwn), PR 3794
---
- Derek 2026-12-21 9:37 AM ET: "cat pass like shakes a little and stuff loading in when clicked from here" (Shop CatPass tab, Open the CatPass). 4th lag report after passOpenFast, passOpenSmooth, passKeep.
- Real cause (measured, gate scene PassSteady at ipadminidev): Motion.popIn's MotionScale changes the layer width and card size each frame; CatPassWindow's layer width listener and fillCheck redrew the whole window on 9 pop frames (~76 pieces each). Each draw rebuilt CatPassInfo's row and the Next big / page button pictures, so they stood empty (Derek's blank boxes).
- Fix passSteady: width divided by pop (popNow), fillCheck waits for pop, info row rebuilt only on key change, pictures drawn only on change, more pictures warmed. Stray "Label" over "Paid": outline fillers (TextInkPlugs) drawn with a new label's default text; words now set before parenting. Not reproduced in the gate.
- Derek 2026-12-21 9:52 AM: "why can i toggle hammer on in battlepass decor section". Hammer = WEAR_ICONS Build fallback for owned built, pack, pattern looks. passPageOwn keeps them off the CatPass page (Looks window has them). Vault line in menu-screens.md.
- Trap: in --devstate a new switch is pinned on (h.flag false ignored); stash src/client to see the scene fail on old code. Gate draws no real pictures.
