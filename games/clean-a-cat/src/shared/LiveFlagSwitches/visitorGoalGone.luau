--!strict
-- visitorGoalGone: issue 4280: the goal Wash a special visitor's cat is gone from the goal track. It is never offered,
-- so a save on it moves to the next goal at the next check with no pay (GuideRules.GONE, available). Special visitors
-- still come. With crateGoal on, the next goal Open a crate leads to a stand while no crate is held (CrateGoalRules).
-- Needs guideQuest.
return { default = "off" }
