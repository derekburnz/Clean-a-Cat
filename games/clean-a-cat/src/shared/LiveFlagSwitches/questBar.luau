--!strict
-- questBar: the Main Quest card is the same size at every step, and one bar under the words shows how many of the ten
-- quests are done (issue 4760; Derek 2026-12-27: "with a progress bar and consistent sizing (so remove some text if
-- needed pre step)"). Read by UI/HUD/QuestTracker through shared/GoalCardRules, drawn by UI/HUD/GoalCard. Only looks:
-- no remote, no save. Needs questTen (a longer list keeps the old card) and goalCardFill. First session change.
return { default = "off" }
