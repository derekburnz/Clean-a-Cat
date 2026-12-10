--!strict
-- helperAway: (issue 2785, Derek 2026-12-10: "up to 24h their should be earning offline based on helper income") hired
-- helpers keep washing while the player is away: on join the server pays half their steady pay on Common cats at their
-- levels for the time since the save's last leave, at most 24 hours, nothing under a minute (HelperAwayRules,
-- HelperAwayService, DataService.lastSeenAtLoad); the coins join the coin pill's while away tag with the helpers'
-- picture in front (needs awayCoins, else a notice), and the pause summary gets a helpers row with a full day's most
-- (needs pauseSummary); needs workers; server and client; off by default
return { default = "off" }
