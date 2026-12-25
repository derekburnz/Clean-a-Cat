---
name: gift-arrow-once
description: Gift arrow gone on claim (goGone, 4144) and one pop up for a gift's crate (giftOnce, 4145), PR 4151
---
Derek, 2026-12-23 about 5:55 PM ET: "the arrow to find your gift stays pointing for a couple seconds even after already claimed" and "gift pop up when landing on crate shows twice its repitive". Also that day: "remember to make issues for all issues i say" (one issue per item he reports).

- goGone (issue 4144): cause was Go's floor arrow (GuideController.go, Spa/FloorTrail) only ending on its 12 s timer (GuideViewRules.GO_SECONDS). Now it ends when the goal is done or the Player attribute GoalGiftAt clears (shared/GoGoneRules, GuideController spotGo and spotCheck). Town stand visit arrows are fixed by the same rule. The gift box also goes on the attribute's change.
- giftOnce (issue 4145): cause read from code, not seen in Studio: the gift roll shows the crate, then CrateController's first crate line "You got a crate! Open it in Pets" pops as a second big pop up for a player with no pet (giftFirst makes a new player's first gift a crate). Now the line waits 0.5 s and stays away when TownGiftOpened gave a crate (shared/GiftOnceRules). If Derek still sees two pop ups with giftOnce on, the cause is elsewhere: look at TownGiftRoll's queue and the goal payout notice.
- Both client only, off by default, one PR because a thread has one branch.
- Traps: the cloud test shim's typeof on a Vector3 is not "Vector3", so a pure rule must compare places as plain values; luau-lsp refuses unknown ~= Vector3, cast both to any. A full prepush quick run takes about 12 minutes now (scene and leak checks), longer than one 10 minute foreground wait.
