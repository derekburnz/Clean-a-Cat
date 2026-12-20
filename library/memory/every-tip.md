---
name: every-tip
description: Show-how tip on every wash step, 2 s idle (issue 3502, everyTip, PR 3545): audit gaps, traps
---
- Derek 2026-12-17 6:42 PM ET: tips missing on many steps, e.g. finger on the camera's red button; show first time and if the player has not acted within 2 s of the step starting. Vault line added to wash-loop.md.
- Audit gaps found (dev switches): photo tip never showed while photoTap is on (ShowHow still hid it for washNoWait's self snap); hand dry (dryHold) had no tip (meter step "dry" runs in stage fluffed, so the hint waited for a bow); perfume tip only with kidWords; Take/Tub tasks pointed only the first time ever; idle wait was 3 s.
- Fix: shared/EveryTipRules (IDLE_WAIT 2, dry and perfume = hold, photoHidden, task repeat after 2 s standing still via Humanoid.MoveDirection), ShowHow.luau, ScrubController.hintSpot gives the cat box for dry and perfume. Gate scenes EveryTip.luau.
- Traps: `uigate.mjs --scene` needs an exact scene name (a file name like EveryTip runs nothing and still "passes"). Local `prepush.sh --full` takes over an hour on 4 cores and hits the cloud background limit; run the touched scenes with `--gated` instead.
