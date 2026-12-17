---
name: stands-walk-up
description: Town stands not opening on walk-up (issue 3309, ringDoorCat, PR 3321): cause, harness method, live step
---
- Derek 2026-12-16 9:06 AM ET on live: "none of the stands actually open their menus when going up to them". Issue 3309, PR 3321, switch ringDoorCat (client only, off by default, on in dev with its publish).
- Cause: WalkUpController calm() wanted Player attribute CarryCat nil. The server sets it "door" whenever the next customer's cat waits at the front (nearly always with an empty tub), "arms" when carried, and a cat in the tub is a wash. So a ring almost never opened in a running spa. Fix: WalkUpRules.carried, only "arms" blocks with the switch on.
- Live: needs ringDoorCat set on after the live publish that holds PR 3321 (Derek's word for the live switch).
- Why QA rounds missed it: the UI gate and navcrawl never start WalkUpController and have no CarryCat. Method that reproduces it: navcrawl's start-up with a switch list, then a Luau file that builds Workspace.SpaPlots.Town.Stations.Town<station> models (attribute TownAsset, a PrimaryPart), a character with HumanoidRootPart, ReplicatedStorage TownRing true, player TutorialDone true, requires WalkUpController (Init with TownStallController, GiftCardController, FeedbackStandController and a stub AdventController.view), Start, UIShim.advance past 10 s, then moves the root onto each ring and reads UI.isOpen. About 30 s a run. Not in the repo (was in /tmp); a tools issue could add it as a check.
- Live switch state without a live run: read the newest flags.yml compare log (gh api actions/jobs/<id>/logs works from a cloud thread); live = dev minus its "ON in dev, not on in live" list.
- Not changed: a cat in the tub while the player is away still counts as a wash (cannot happen with washScreen on: no Walk button). TownMapController.carrying() also reads CarryCat ~= nil (door counts); not looked into.
