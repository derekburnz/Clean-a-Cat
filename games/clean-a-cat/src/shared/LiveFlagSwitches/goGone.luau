--!strict
-- goGone: (issue 4144, Derek 2026-12-23: "the arrow to find your gift stays pointing for a couple seconds even after
-- already claimed") Go's floor arrow to a place goes the moment its goal is done, and the arrow to the "Find your
-- gift" gift goes the moment the gift is picked up; the gift's box goes in that same moment. Before, the arrow stayed
-- for its full 12 seconds. GuideController, GoalVarietyController, GoGoneRules. Needs guideGo. Client only.
return { default = "off" }
