--!strict
-- dailyGoal: the goal "Claim a check in gift" works at once (issue 4136; Derek 2026-12-23: "the open daily gift
-- should take you to daily gift page not the timed gifts page and it should let you claim the \"today\" one"). A new
-- save's first daily gift waits from the start, not from 3:45 of play (CheckinRules.firstAt, read by the server's
-- CheckinService; only with checkinTap, where the card never opens by itself), and while the Next goal's Go leads
-- to a Rewards tab the Rewards button opens that tab (RewardsOneRules.goalTab, read by UI/init). Needs checkinCard;
-- the tab part needs rewardsOne and guideQuest. First session.
return { default = "off" }
