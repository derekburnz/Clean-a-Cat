---
name: print-gone
description: Big photo print gone before the wash recap (issue 3500, printGone, PR 3542): cause, design, traps
---
- Derek 2026-12-17 6:43 PM ET: the big print (bigPrint) "shows over nice wash! menu for wash recap for a little bit ... should dissapear". Vault line added in wash-loop.md: effects never sit over a menu.
- Cause: BigPrint flew into the recap card for FLY 0.25 s after the print's end, and the card draws at the print's end (washFinal CARD_BEFORE 0). The print layer CleanACat_Fx_PhotoFlash has DisplayOrder 40, over the recap.
- printGone (off by default, client only, needs bigPrint): print shrinks to 0.85 and fades from 0.22 s before the print's end and is gone 0.04 s before it; no flight. If a recap card or strip is seen sooner it hides that frame. No timing change. Gate scene BigPrintGoneBeforeRecap.
- Traps: prepush --full's whole UI gate ran past a cloud thread's 30 min background limit; run the feature's scenes with `node uigate.mjs --gated --scene <Name>` instead and note it on the PR. Not seen in Studio yet.
