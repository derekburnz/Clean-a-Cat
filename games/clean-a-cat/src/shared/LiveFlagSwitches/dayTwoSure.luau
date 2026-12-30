--!strict
-- dayTwoSure: (issue 5297) every new player gets day 2's gift (the Epic pet of dailyRich) on the next day they come
-- back, whether or not they claimed day 1. A save that never claimed, on a later day of its own calendar than its
-- first join, has days 1 and 2 waiting together and one claim pays both (CheckinRules.ready, CheckinService). The
-- leaving screen then says TOMORROW also while day 1 waits (LeaveLoudRules). Needs checkinCard, createdStamp, and
-- dailyRich for the pet. No save field, no remote change.
return { default = "off" }
