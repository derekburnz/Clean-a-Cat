--!strict
-- questClaimRow (issue 3780, Derek 2026-12-21: "move claim all for quests menu to be in line with the
-- today/thisweek/awards just on the right of it not its own claim all row"): the Quests window's Claim all is a
-- compact button at the right end of the tab row, on every tab, while two or more award stars wait; the Awards tab's
-- own Claim all row goes. The Quests button's red "!" also follows the Awards list itself. Read by UI/QuestBook,
-- UI/QuestTabs and Controllers/AchievementController. Needs claimAll, claimAllMiddle, questPassAwards. Client only.
return { default = "off" }
