--!strict
-- dailyRich: (issue 4739, Derek 2026-12-27: "promise a really good reward for day 2 and update loot table no need to
-- be stingy") the 7 day Daily card pays far better gifts: day 2 a sure Epic pet (Dragon), day 3 two Royal Crates, day
-- 4 two Star Crates, day 5 three Royal Crates, day 6 three Star Crates, day 7 a sure Legendary pet (King) with coins;
-- day 1 stays a Royal Crate. Read by CheckinRules.rewards (RICH_REWARDS), so CheckinService pays and the Daily card,
-- the leaving screen and the Treats Board draw the same list. Needs checkinCard and checkinBest; takes the place of
-- checkinNoSkip while on. Nothing sold, no save field, no remote change.
return { default = "off" }
