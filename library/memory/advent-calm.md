---
name: advent-calm
description: Only today's advent door gold, days to come plain (issue 4008, adventCalm, PR 4044)
---
- Derek 2026-12-22 5:22 PM ET: "the advent days are highlighted weirdly like 24 is highlighted when its not 23 yet...".
- Cause: AdventCard drew door 24 gold in every state but opened and missed, and adventLook's festive colours on doors to come read as a highlight.
- Switch adventCalm (off, client look only): AdventViewRules.paint. The door to open now is gold with the green rim; doors to come are plain cream, dimmed gift, small clock (existing Clock icon). Opened and missed doors unchanged.
- Gate traps: dev sizes (phonedev) keep every switch on, so a "before" picture or a switch off proof needs a plain size (phone) with warmTheme and warmGreys set in the scene. Existing order leak, not from this PR: TabFillGifts at fire7dev fails after AdventLate, AdventHiddenPlain, TabFillFirst in a picked subset.
- Pictures: shared folder work/4008-advent-calm/before-after.png.
