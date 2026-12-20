---
name: gate-order-leaks
description: UI gate order leaks of issue 3561 (PR 3562): causes, fixes, fast bisect method
---
- Issue 3561 / PR 3562 (2026-12-18). Three order leaks in the full window scene list at dev sizes, plus menuFrame should-fixes from PR 3560.
- fire7dev Pets taps 43.1 px: real in game. Once Looks (Pets group tab) was drawn, Pets no longer hung from the room top as the "unknown tallest"; place() shrank it to fit its X (0.7877) and tabRowFirst kept that scale. Fix switch tallTuck (Window keepOnScreen: shrunk only for its X -> hang from top, X tucked, own scale).
- notchdev TabRowStillGifts: every window redraws closed at setup before the notch side strips narrow the layer (844 vs ~750 px), so wantedWidth was 125 design px too wide. Fix switch groupRoom (groupWidth skips a member's width asked for another room width).
- notchdev TabRowStillGiftFirst: RewardsOneDaily left Daily's group place/height; RewardsOne close now calls Window.forget().
- menuFrame: pieces and 7 hooks built on first place() with the switch on; off shows badge and home title again. Scenes MenuFrameOff.luau.
- Method: list scene names by printing `names` in uigate.mjs (temp patch), bisect in quarters in parallel (4 cores), then probe with `task.spawn(error, "PROBE ...", 0)` from a scene plus a temporary debug accessor on the module (Window._dbg returning locals). A 220 scene list takes ~25 min per size.
- New switches are on at dev-state gate sizes at once: devSwitches() is every LiveFlags key not in dev-switch-hold.txt.
