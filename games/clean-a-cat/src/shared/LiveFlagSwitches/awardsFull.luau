--!strict
-- awardsFull (issue 3790, Derek 2026-12-21: "quests seem to have achivements missing at start for some reason"): the
-- server sends the award rows again to every open player once it has read the live switches and whenever a track's
-- switch changes, so a track behind a switch (crates, dirty, bows) is never left out of the first list. Read by
-- server/Services/AchievementService. Needs achievements.
return { default = "off" }
