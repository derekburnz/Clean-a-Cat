---
name: market-room
description: Stall renamed Market, its price buttons and phone cards, town names off the HUD
---
- Derek 2026-12-22 10:08 AM ET: "rename pet stall to market". He means the Travelling Stall (sign said Pet Stall). Players read Market everywhere; code names keep Stall (issue 3942, PR 3956, no switch).
- Derek 2026-12-22: "the red money/money buttons are just a little too big in market that make it collide with sides": switch marketRoom (issue 3887, PR 3973, needs stallTrim). Smaller price button on every screen; on a phone the cards lie on their side two across and the odds list is two across.
- signClear (issue 3894, needs stationLayout): town names hide over HUD pieces and the top bar, and match their windows (What's new, Winter Bells or Event Booth, Send feedback). Real camera movement was not tested in the cloud, only on dev.
- Traps: Kit.outlined has AutomaticSize XY, so a long word grows past its Size and under a button; set AutomaticSize None. Words never draw under 19 design px on a phone. The gate size phonecomfort needs textSizeFit on in the scene to match dev. Vault page menu-screens.md conflicts often: merge main right before the PR.
