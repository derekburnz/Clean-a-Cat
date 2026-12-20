---
name: recap-even
description: Recap coin row boxes all the same size (issue 3501, recapEven, PR 3539): cause, design, limits
---
- Derek 2026-12-17 6:43 PM ET, picture of an eight row recap: "the boxes sizes are not consistent and some are longer / miscentered".
- Cause: recapTidy's pairSplit gave the two rows of a line widths by need, and a lone last row took its own width from the left.
- Build (PR 3539, switch recapEven, needs recapTidy, client only): RecapEvenRules (width, say), UI/Recap drawRows `even` arg: every paired row half the line, lone last row centred (pair list centred), long words shrink by fitRow. The pass row "Nx Coins and Golden Sponge" says "Nx Coins + Sponge" (it shrank to tiny text in a half on phones). Gate scenes RecapEvenPicture, RecapEvenLone fail with the switch off.
- Pictures: shared folder work/3501-recap-even/. Rendering gate SVGs to PNG: Playwright screenshot of the svg file at its own size.
- Trap: prepush --full's UI gate runs over 30 min, longer than a background shell lives; run the touched scenes at all sizes (`--gated --devices --scene ... --jobs 6`, about 6 min) and note it on the PR.
