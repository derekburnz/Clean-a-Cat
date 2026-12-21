--!strict
-- dailyFive (issue 3780, Derek 2026-12-21: "make it 5 not 3"): a day has five daily quests, drawn from the pool and
-- three more pool quests (QuestRules.DAILY_MORE); a day already drawn with fewer is topped up at once. Weekly stays
-- three. Read by QuestRules.dailyCount and refresh (server, QuestService). Needs quests; wins over dailyThree.
return { default = "off" }
