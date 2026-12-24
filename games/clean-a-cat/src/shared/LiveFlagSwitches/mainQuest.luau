--!strict
-- mainQuest (issue 4175, Derek 2026-12-23: "change goal to be called main quest, or storyline"): the guide's goals
-- are called "Main Quest" wherever a player reads their name: the goal card's heading ("Main Quest 5 / 24" in place
-- of "Goal 5 / 24", "Main Quest" in place of "Next goal") and the stuck pointer's card. Words only: no goal, reward
-- or save changes. Read by shared/MainQuestRules (UI/HUD/QuestTracker, UI/StuckPointer). Needs nothing.
return { default = "off" }
