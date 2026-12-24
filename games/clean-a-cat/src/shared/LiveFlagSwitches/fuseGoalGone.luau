--!strict
-- fuseGoalGone: issue 4185: the goal Fuse three pets is gone from the goal track. It is never offered, so a save on it
-- moves to the next goal at the next check with no pay (GuideRules.GONE, available). Needs guideQuest.
return { default = "off" }
