--!strict
-- barRound: a rounded progress bar's fill never pokes out past the bar's round ends (issue 3734 batch; Derek
-- 2026-12-21). BarRoundRules.size; read by UI/HUD/GoalCard (the goal card's bar), UI/QuestBook and UI/QuestTabs (the
-- quest rows' bars).
return { default = "off" }
