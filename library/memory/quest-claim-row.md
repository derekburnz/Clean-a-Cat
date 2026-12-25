---
name: quest-claim-row
description: Quests Claim all in tab row, Quests "!", close rows, 5 dailies, Awards on join (3780, 3790, PR 3817)
---
- Derek 2026-12-21 9:57 AM ET: Quests Claim all "in line with the today/thisweek/awards just on the right of it not its own claim all row", small red "!" on the Quests button when anything waits; "too much space between today's quests and make it 5 not 3"; weekly stays 3 "closer together"; "awards section of quest menu is a good example of what looks good". 10:03 AM: "quests seem to have achivements missing at start". Vault lines added (window-parts, menus-and-windows).
- Switches: questClaimRow (UI/QuestBook tab row, QuestTabs.rowClaimAll/setRowFits, ClaimAllButton bare variant), questTight (no RoomFill spread or fill on Today/This week; list height from those two tabs), dailyFive (QuestRules.DAILY_MORE wash10/special1/dirt4x2, top-up of a day already drawn), awardsFull (AchievementService resends rows on LiveFlags read and track switch change).
- Cause of missing awards: rows sent at save load before the server read switches; tracks behind pets, dirtLevels, bowTiers were left out.
- Quests "!" already existed for award stars (AchievementController, attribute AchievementsWaiting); questClaimRow also lights it from the Awards list.
- Traps: drawTop's button is min(tap, h-6) tall, so pass h = tabH + 6 or the tap check fails. On phones only the bare (gift + count) button fits; at phonecomfort not even that, so the Awards row comes back there. The gate's old Quests scene (2 dailies) shows a band under stacked rows: allowed in uigate-window-allow.txt.
- Derek 2026-12-22 9:48 AM ET: "even if there is only 1 thing to claim in quests show the claim all button". Issue 3910, switch questClaimOne, PR 3941 (ClaimAllRules.questOffer). Quests only; Play gifts, Index and CatPass keep two or more.
