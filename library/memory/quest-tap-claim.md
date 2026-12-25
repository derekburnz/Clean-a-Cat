---
name: quest-tap-claim
description: Main Quests wait for a tap on Claim (issue 4297, questTapClaim, PR 4324)
---
- Derek 2026-12-24 9:55 AM ET: "issue - make quests something that needs to be claimed not auto claim". Replaces his 2026-12-16 ask that goals pay by themselves ("clicking claim is boring", goalAutoClaim, issue 3334, note goal-card-claim). goalAutoClaim stays on underneath for rollback; questTapClaim wins.
- Kept from auto claim: goal seen done in 0.4 s, coins fly, small pill in Go's place (he removed the giant Claim button on 12-16).
- Thread's picks: a waiting quest stays claimable after a rejoin and when its cause is undone; washes while it waits count for the next quest (save key guideWait, top level); 0.6 s after a claim a tap does not press the next Go, so a double tap opens no window.
- Daily, weekly and award quests already needed a tap.
- Traps: Kit.textGrow is 0 with textSizeFit off, so size a pill by the word's TextBounds at largest text. uigate.mjs --sizes with all sizes runs them all at once and runs out of memory: pass --jobs 3.
- Not yet seen in Studio or on a phone.
