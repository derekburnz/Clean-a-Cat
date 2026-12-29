--!strict
-- finaleShow: the Main Quest's final scene shows a dream spa going up to Level 3, busy and full of looks, and its Skip
-- button fills up for 3 seconds before it works (issue 5136, Derek 2026-12-29). Read by server/Services/
-- FinaleShowService, client/Effects/FinaleStage and client/Effects/QuestFinale. Needs questFinale on; off, the scene
-- shows the player's own spa and Skip works at once.
return { default = "off" }
