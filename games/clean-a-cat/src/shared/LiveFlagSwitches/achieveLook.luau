--!strict
-- achieveLook (issue 5174, Derek 2026-12-29: "make the coloring contrast better for awards menu and rename awards menu
-- to achievements and give it a better icon"): the Quests window's Awards tab is called Achievements with a trophy, and
-- its tracks and titles are strong coloured cards like the quest cards, with the prize as a picture. Looks and words
-- only. Read by UI/QuestTabs, UI/QuestBook, QuestTabsViewRules and CrateShelfRules; drawn by UI/AchievementCards.
return { default = "off" }
