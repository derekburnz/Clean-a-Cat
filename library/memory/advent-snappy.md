---
name: advent-snappy
description: Advent tap opens at once (adventSnappy, 3578) and prizes hidden until opened (adventHidden, 3579), PR 3618
---
- Derek 2026-12-19 7:42 PM ET: "advent callendar claim button sometimes doesnt work right away or takes time". 7:43 PM: "next reward is not clear on advent calendar and should be like a hidden thing until opened and uncovered".
- Causes of the slow Claim: the card changed only after the server round trip; AdventController redraws every 20 s and AdventCard.set rebuilt all 24 doors even with no change, destroying the door under a finger mid tap.
- adventSnappy (client): pending doors in AdventController (AdventViewRules.merge, 5 s give-up), AdventCard.set skips a redraw when AdventViewRules.same. Server untouched.
- adventHidden (client): shut doors draw Gift and "?", a CanvasGroup cover fades off on open (none with Reduced Motion). Prizes are fixed and free, so no odds needed. The square's board already hid prizes.
- Gate scene AdventHidden (with and without adventLook). Full UI gate is slow on a cloud thread (over 20 min).
- Gate trap (PR 3651, issue 3647): a scene file's `close` runs after EVERY scene in the gate (Scenes.add chains it into Scenes.close), not just its own file. AdventHidden's close opens the card in the plain look each time; guard such a close with a flag the file's own scenes set.
- Issue 3647 open: a reopened advent card (adventLook) is placed from its stale last drawing, so the X can stand over the coin pill at phone. Emptying the card on hide fixed the X but caused loadsin, offscreen and tap findings. Handoff and next step are on the issue.
