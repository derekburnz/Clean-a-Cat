---
name: tip-settles
description: Nightly red 2026-12-24 (issue 4335, PR 4340): tip pill loop, order-only jitter
---
- "ButtonPicsSupplies jitter: TextColor3 changed 40 times" at phonecomfort was not Supplies: the tutorial tip pill (HUD/TipLine) never settled at the largest text size and redrew the HUD every frame, also while hidden. The jitter hits HUD/Root/Friends/Chip/Row/Text, the one colour every HUD redraw writes twice under warmTheme.
- Players could not hit it: oneTracker is on in live and dev, and with it the pill only narrows. Fix makes that so without the switch; scene TipSettles.
- The scene passed alone and on e586fbc5: the loop starts in FirstCalm (long tip) and may or may not stop, depending on the scenes before.
- Trap: the gate's log names the scene of a jitter, not the piece. Fast way: log the watch lines in uigate.mjs, add debug.traceback on the property write in ui-shim's __newindex, and run the scenes before it in 4 chunks side by side, each ending in the red scene (about 5 min a round).
- Next red, same day (run 51649902619): WindowSteadyPopPetsTimes at a06dev and smallphonedev, "1 of 24 opens". Test fault, fixed in PR 4343: a scene file's `close` runs after EVERY scene of the gate, not only its own. ShelfPages' close wiped the Pets card's FillSpare and FillUsed while its list still had the fill drawn. A `close` that resets shared state must return early unless one of its own scenes ran, and must clear before the redraw.
