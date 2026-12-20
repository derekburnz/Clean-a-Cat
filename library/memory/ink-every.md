---
name: ink-every
description: Green on green "Nice!" (issue 3517, inkEvery, PR 3526): cause, fix, traps
---
- Derek 2026-12-17 6:52 PM ET: "I said change the nice button to not be green on green" (pet reveal card "Nice!"). Repeat of his 2026-12-16 call; sureClean (3283) only fixed the second tap confirm buttons.
- Cause: a UIGradient tints its parent's own text. Window.button puts the gradient on the TextButton, so its white words draw in the button's colour. ButtonInk.watch (window cards) redraws words in a child InkWords label the gradient does not reach; RewardPop and other popups are not window cards.
- Fix: switch inkEvery, ButtonInk.own(b) called from Window.button, so every Window.button gets InkWords wherever it sits. Not held in dev, so it turns on with the publish.
- Traps: the cloud gate does not draw gradient tints, so a "before" picture from the gate shows white words; use a device screenshot. Gated run of 18 popup scenes at all 18 sizes: about 3 min with --jobs 6. Any TextButton with its own UIGradient and white words (not Window.button) still has the same problem.
