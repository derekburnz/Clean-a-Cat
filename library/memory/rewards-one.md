---
name: rewards-one
description: One Rewards window and the Quests/Rewards HUD swap (issue 3529, rewardsOne, PR 3538)
---
- Derek 2026-12-17 7:04 PM ET: "the quests should be in the time reward slot and the swap its spots but merge playgifts/dailygifts/advent calendar into one and use red exclamation marks to show rewards ready". Vault lines added (ui-and-look, menus-and-windows).
- Build (switch rewardsOne, off, client only, needs hudQuick + topIconRow): Daily (Checkin) leads one tab group with Advent, Play gifts and the free cat; the play gifts' own group is retired (WindowTabs.retire). Top row: Invite, Rewards present (row 2, Quests' old place), CatPass, gear. Left menu: Quests at Claim's old place (5th). Claim has no button; SideButtons.find("PlayGifts") returns the Rewards button so guide arrows follow.
- Red "!": SideButtons keeps each window's own alert (ownAlert); the Rewards button lights if any tab waits (RewardsOneRules.lit); tabs show only their own. Tap opens the first tab with a reward ready, else Daily.
- Not done: no new icon (reuses Gift picture); a pill-mode word for the button (topIconRow off) still says Daily.
- Gate: scenes RewardsOne, RewardsOneGifts, RewardsOneDaily passed at all 18 gated sizes. Pictures: shared folder work/3529-rewards-one/.
