--!strict
-- goalFunnel: the goals funnel goals_v1 (issue 4010, shared/GoalFunnelRules.luau,
-- server/Services/GoalFunnelService.luau): the first goal shown, then one step for each Next goal done, once per
-- save, so Creator Hub shows which goal players stop at. Needs guideQuest with goalPath or spaTiers. Analytics only:
-- players see nothing.
return { default = "off" }
