---
name: tip-lip
description: Oversized dark lip on the Open the box tip pill and E key on phone prompts (issue 3742, PR 3779)
---
- Derek 2026-12-21 9:32 AM ET, Studio phone test screenshot: "this looks super buggy on mobile test". Also asked "make sure pc has correct version of studio" (passed to coordinator for Sync-Agent's PC batch).
- Cause 1: TipLine's lip was a separate ink frame sized from pill.AbsoluteSize / UIScale; on a phone it drew far wider and taller than the pill. Switch tipLip: lip is the pill's own ink "Back" frame (AutomaticSize XY, bottom padding LIP), holder AutomaticSize too. Never size a shape from AbsoluteSize when AutomaticSize can carry it.
- Cause 2: PromptController shows a key from the prompt's input type; Roblox reports the last input, so a keyboard press in Studio's phone view gives "E". Switch touchKey: touch and no keyboard shows no key. A real phone already showed none.
- Gate scene TipLip. prepush --screens 5.6 min for 16 scenes; quick set about 8 min. Code map line needed for each new switch (vault check fails without it).
