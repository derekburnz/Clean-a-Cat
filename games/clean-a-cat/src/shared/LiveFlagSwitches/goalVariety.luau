--!strict
-- goalVariety: Next goal list adds goals that send a player somewhere: Find your gift (a gift only that player sees,
-- with its own red ! and the Go arrow, kept until found), Visit a town stand (Travelling Stall, Top Players board,
-- What's new board) and Open 3 crates, placed after the check in gift and between the build goals (GuideRules.VARIETY,
-- GoalVarietyRules, GoalVarietyService, GoalVarietyController). Needs guideQuest and a goal list on PATH (goalPath or
-- spaTiers); the town goals need townRing; first session; off by default.
return { default = "off" }
