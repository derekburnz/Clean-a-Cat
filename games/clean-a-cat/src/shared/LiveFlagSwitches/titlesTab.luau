--!strict
-- titlesTab (issue 5220, Derek 2026-12-29: "make a better section for titles inside quests (have it have its own tab so
-- it can be found)"; issue 5308, 2026-12-30: "organize the titles area better and more clean"): the Quests window gets a
-- Titles tab after Achievements: the title worn now, then your titles, then the next one of each achievement. They leave
-- the foot of the Achievements tab. Client only: the server's titles, wears and saves are as before. Needs
-- questPassAwards and achievementTitles. Read by UI/QuestTabs; drawn by UI/TitleCards.
return { default = "off" }
