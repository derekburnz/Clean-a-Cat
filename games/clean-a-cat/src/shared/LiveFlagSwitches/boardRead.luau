--!strict
-- boardRead: (issue 3315, Derek 2026-12-16: "easy to read through without hitting look ... can use more text") the
-- What's new board reads straight off its screen: three updates at most, each a big headline, one plain sentence and
-- a date in words ("Dec 15"), newest first, an event with its small square pictures until its last day, and one foot line that
-- counts the small fixes. The Look window lists every update with its longer words and the small fixes in a short
-- list of their own. Off: the old picture tiles (BoardReadViewRules, UI/BoardReadView, UI/BoardView); needs
-- streetBoard; client only; no remote, save field or number.
return { default = "off" }
