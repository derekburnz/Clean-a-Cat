--!strict
-- comeBackNotify: (issue 2298, Derek 2026-12-08: "send it every single day for you've earned this much, come back to
-- the game") a player who leaves with window cats gets "Your spa earned {coins} coins while you were away!" a day
-- later and each day after for NotifyRules.COMEBACK_DAYS days, through Roblox experience notifications (opted in
-- players 13 and over only), at most one a day with the build and hotel messages; coming back stops it. NotifyService
-- (own MemoryStore queue CleanACat_ComeBackQueue), NotifyRules. Sends nothing until the away_coins string id is in
-- NotifyRules.COMEBACK_MESSAGE_IDS; joins from any notification log notify_join.
return { default = "off" }
