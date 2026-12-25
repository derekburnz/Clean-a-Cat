---
name: arrow-clear
description: Yellow arrows off paid buttons and words, one at a time (issue 3884, PR 3988)
---
- From the 2026-12-22 Studio bug run (findings 8, 25). Causes: OpenArrowController's edge arrow ignored the HUD; the arrow over Take was UI/HUD/ShowHow's task finger (not PickupPointer); GuideArrow only knew left or right, so on a phone's one line menu Upgrade's arrow covered Index.
- Fix (switch arrowClear, off, client only): shared/ArrowClearRules (nudge, side, turn order guide > edge > finger > pickup) and UI/ArrowRoom (reads HUD buttons and words every 0.5 s). Paid = words with "Robux" or a frame named in ArrowRoom PAID (StarterAd, Offers, Starter, CoinBoost); a new paid HUD offer must be added there. With only a paid spot left the arrow hides.
- Walled in on every side (Shop in the phone and TV menu): the guide arrow shrinks and leans over its own button's picture, lifted clear of the caption. Roblox's top left icons are a kept clear zone (GuiService.TopbarInset). A round top row icon has no free side: least bad unpaid spot.
- Not joined to the turn order: FloorTrail's arrow, PillPointer, StuckPointer, Spotlight, PressHint, BuildTracker's paw.
- Gate traps: dev-state sizes pin every switch on, so prove "fails with the switch off" at desktop, ipadmini or phone. prepush --screens caps at 20 scenes and left the PR's own ArrowClear scenes out: run them by name with uigate.mjs --sizes ... --jobs 4. --scene wants exact scene names. The cloud Vector2 has no Min or Max.
- Not yet seen in Studio or on dev.
