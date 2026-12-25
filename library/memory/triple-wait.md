---
name: triple-wait
description: No 3x Coins card in the Shop until 2x is owned (issue 4301, tripleWait, PR 4316)
---
- Derek 2026-12-24 10:00 AM ET, with a picture of the greyed "Needs 2x" card: "issue - don't even show 3x money in passes until 2x is boguht". Replaces the greyed card of coinSideBySide (issue 2181).
- Built (switch tripleWait, off by default): the rule is Passes.shown in shared/Passes. Card row fills itself, 3x shows at once after the 2x buy.
- Same PR, switch strikeClear: the crossed out old price on Shop buttons is plain ink with a thin red line on every screen (the thread's pick after the coordinator's note that it could hardly be read).
- Left alone on purpose: Starter Pack and Every Pass still list 3x as part of what they give; HUD offers already skipped 3x before 2x.
