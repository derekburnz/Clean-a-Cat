--!strict
-- boardsGoalGone: issue 4185: the goal Visit the Top Players board is gone from the goal track. It is never offered,
-- so a save on it moves to the next goal at the next check with no pay (GuideRules.available, GONE_STEP). Needs
-- guideQuest.
return { default = "off" }
