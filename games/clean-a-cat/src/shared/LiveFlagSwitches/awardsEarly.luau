--!strict
-- awardsEarly (issue 4296, Derek 2026-12-24: "achievement missing from quests menu"): the achievements open just before
-- the Quests button does (about 6 minutes of play), not at 1 hour, so the Quests window always has its Awards tab.
-- Tiers, rewards and the CatPass daily limit stay the same. Read by AchievementRules.isOpen. Needs achievements.
return { default = "off" }
