---
name: tap-answers-late
description: A Claim, Open or Buy tap does nothing for a moment, or a tap is lost, while the client waits on the server
tags: [vault, recurring, ui, gameplay]
areas: [ui, gameplay]
match: ["respond instantly", "responds instantly", "does nothing right away", "takes a while", "not responsive", "unresponsive", "slow to respond", "tap does nothing", "slow rinse start"]
---
# A tap answers late

**Area:** ui, gameplay

**Keeps happening:** A button sends a remote and redraws only when the server's new state comes back, or a busy flag drops taps, so the player taps, sees nothing, and taps again.

**Seen:** wash steps must answer at once (wash-loop page, 2026-12-15); slow rinse start (issue 3305, rinseNow); advent door Claim and OPEN slow or ignored (Derek 2026-12-19, issue 3578); 7 day board claim in the spa laggy (Derek 2026-12-22, issue 3871).

**Check:** On tap, the button and its card change the same frame (pressed look, door opening, a soft "claimed" state); the server still decides and the client puts the card back if it refuses. A second tap while one is in flight is either ignored with the pressed look kept, or queued, never silently lost. The remote stays validated and rate limited (skill `remote-security-checklist`): the instant answer is only a look.

**Who checks:** Author; Review-QA (fail).

**Why it matters:** Kids tap again and again when nothing happens; a late answer reads as broken.

Back to [checks](../checks.md) · [vault home](../README.md)
