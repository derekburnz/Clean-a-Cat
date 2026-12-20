---
name: odds-soft
description: Quieter Daily card odds badge (issue 3505, switch oddsSoft, PR 3524): design, traps
---
Derek 2026-12-17 6:46 PM ET: "make the green % of the daily rewards less standing out it kinda overshows on the rewards".

Build (switch oddsSoft, off by default): OddsBadge.soften restyles a badge on the Daily card only (CheckinCard drawTile and drawBigTile). The badge is 0.68 of the old size with an 18 real px floor, white with a 1.5 px pink rim (E58BB0) and a berry "%" (A3375F). CatPass and Quest book badges are unchanged. Gate scene OddsSoft.

Traps:
- The old odds badge's tap area was 38 px on the dev Daily layout: attach sizes the tap from Kit.screenScale only, but a window UIScale above it shrinks it. soften multiplies in ancestor UIScales and adds 10% room. Other OddsBadge users still have the old gap.
- On small phones the picture is about 62 px, so the 18 px floor keeps the badge near the old size there. The colour carries the calm look.
- A --full prepush takes over 10 minutes and a container restart can cut it. To check one scene at every size, run `node uigate.mjs --gated --scene <Name>`.
