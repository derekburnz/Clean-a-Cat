--!strict
-- shampooGoal: issue 4167: the goal Upgrade the Brush (Wash 5 cats with toolLevels off) is Use Bubble Shampoo on a
-- cat. It counts only a hand wash that spent a Bubble Shampoo use; Go opens the Supplies tab with the arrow on Buy,
-- then Use, then leads to the next cat; a save with no shampoo and too few coins is topped up to the pack price as the
-- goal comes up (ShampooGoalRules, GuideRules, GuideService, GuideController). Needs spaSupplies and guideQuest. First
-- session.
return { default = "off" }
