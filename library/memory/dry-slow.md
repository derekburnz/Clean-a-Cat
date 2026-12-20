---
name: dry-slow
description: Slower blow dry step (issue 3495, drySlow, PR 3508): numbers, what it adds, traps
---
- Derek 2026-12-17 6:41 PM ET: "the blow dryer mini game is too fast" (dryHold was a 1.5 s hold, help after 3 s idle).
- drySlow (off by default, needs handDryer + dryHold): hold 3.5 s, help after 6 s, brush leaves coat at DAMP 0.5 wet and the dryer dries it as the bar fills (BrushShine.setWet), shakeDroplets every 0.5 s blown, hand wobble at the press, BrushShine.done sparkle + CatMotion.wiggle at the end. Numbers in shared/DryStepRules (SLOW_*). Any non-held dry clears the damp look first (dryThenBows).
- If Derek still finds it fast or now too slow: change SLOW_HOLD_SECONDS only. Not seen in Studio yet.
- Trap: stylua is not on PATH in cloud; it is at /root/.cache/cleanacat-tools/stylua-2.1.0/stylua (prepush prints the diff but does not fix). Vault check wants a code-map line per new switch (library/_shared/code-map/).
