--!strict
-- crateGoalGone: issue 4592: the goal Open 1 crate is gone from the goal track. It is never offered, so a save on it
-- moves to the next goal at the next check (GuideRules.GONE, available); one finished and still waiting for its Claim
-- is paid first (earned). The earlier goal Open a crate stays. The goals funnel is goals_v3 in place of goals_v2 while
-- it is on (GoalFunnelRules). Needs guideQuest and goalVariety; keep crateGoal on.
return { default = "off" }
