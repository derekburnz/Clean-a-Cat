--!strict
-- shampooEarly: issue 4293: the goals "Buy Bubble Shampoo" (new; only a pack bought in the Supplies tab counts) and
-- "Use Bubble Shampoo on a cat" come right after the play gift goal, ahead of the first builds (GuideRules.EARLY_LIST,
-- ShampooGoalRules.early). The coin top up comes with the buy goal. The goals funnel is goals_v2 while it is on. Needs
-- goalVariety, shampooGoal, spaSupplies and visitorGoalGone. First session.
return { default = "off" }
