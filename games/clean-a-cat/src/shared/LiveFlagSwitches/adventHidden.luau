--!strict
-- adventHidden: (issue 3579, Derek 2026-12-19) advent doors not opened yet hide their prize (a wrapped gift and "?"),
-- and the prize is uncovered when the door opens. Read by UI/AdventCard (AdventViewRules.hides). Client only; no prize
-- changes, and the prizes are fixed and free, so there are no odds to show.
return { default = "off" }
