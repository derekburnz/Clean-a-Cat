--!strict
-- checkinNoSkip: (issue 3288, Derek 2026-12-16: "remove the build skip as a reward") the 7 day Daily card gives no
-- saved Finish now: day 3 is 3 Catnip Bubble Bombs and day 6 is 2 Royal Crates; the other days stay. Read by
-- CheckinRules.rewards (NO_SKIP_REWARDS), so CheckinService pays and every card draws the same list. Needs
-- checkinCard and checkinBest; nothing sold, no save field, no remote change.
return { default = "off" }
