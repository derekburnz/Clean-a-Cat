---
name: bubble-veil
description: Wash start "plain blue screen" made soap bubbles (issue 4179, bubbleVeil, PR 4220): cause, design, traps
---
- Derek 2026-12-23 9:02 PM ET (phone, bug run): "fix the animation quick screen when starting cat wash minigame not just the plain blue screen for a second". Issue 4179, switch bubbleVeil, PR 4220. What it becomes was the thread's pick, not his words.
- What the blue screen is: with washGlide on, the old bubble wipe (Effects/BubbleWipe) no longer plays. The cover is WashGlide.veil: one full screen Frame in #DDF5FF, rise 0.12 s, hold until the wash room is ready (0.6 s at most), fall 0.18 s. Called by WashScreenController.cover for the way in and the way out.
- Fix (switch on): WashGlide.veil hands over to Effects/BubbleVeil.play with the same contract. 24 pastel bubbles (blue, pink, cream; white rim, shine) swell up from the bottom row, full at the same `at`, bob 3% in the hold, pop away over the same 0.18 s; the blue fill stays behind them while covered. Reduced Motion: still bubble picture fading. No sound. Camera, room swap and WashScreenController untouched.
- Limits: not seen in Studio or on a device; the look was judged from a browser mock (shared folder work/4179-bubble-veil/). If Derek says it is still too long, the length is the room's hold (WashGlide.MAX_WAIT, prepare in WashScreenController), not the bubbles. If he wants it changed, the knobs are constants at the top of BubbleVeil.
- Traps:
  - Round bubbles on a grid leave the screen corners bare: the first screen run failed at point 0, 0 on five sizes (aspect near 1.5 to 1.8). Centre the column stagger and check the corners on every screen shape in a spec (BubbleVeil.spec does).
  - A rise that ends "at t = at" needs an exact return of 1 at t >= at; the row maths rounds a hair under.
  - Running every gated size in one uigate run got a child killed for memory in the cloud; run one --profile at a time (about 80 s each), then prepush --screens (about 25 min in all with line checks).
  - Running StyLua over tests/ reformats other threads' specs (check.sh only checks src). Format only your own files.
