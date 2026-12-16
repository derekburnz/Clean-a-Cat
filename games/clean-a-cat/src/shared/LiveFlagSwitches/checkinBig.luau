--!strict
-- checkinBig: (issue 3287, Derek 2026-12-16) the 7 day Daily card has no Claim row: the green Claim button sits on
-- the Today card, each day's picture fills its card on a glow with a count on its corner, and once today's gift is
-- taken the next card's tag says "Tomorrow". Read by UI/CheckinCard (CheckinViewRules.BIG_FLAG, count, tag). Needs
-- checkinCard, checkinShow and checkinToday; client only, no server or save change.
return { default = "off" }
