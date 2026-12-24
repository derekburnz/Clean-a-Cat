--!strict
-- muddyGoalGone: issue 4291: the goal Wash 2 muddy cats is gone from the goal track. It is never offered, so a save on
-- it moves to the next goal at the next check with no pay (GuideRules.GONE, available), and the card's count leaves it
-- out (GuideRules.counted). Needs guideQuest.
return { default = "off" }
