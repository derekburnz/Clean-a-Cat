--!strict
-- comeBackReal: (issue 5299) the daily come back message really sends. comeBackNotify counted only window cats, needed
-- strays and had no text. With this on (and comeBackNotify) a player who leaves is told each day, for
-- NotifyRules.COMEBACK_DAYS days, what their next join pays: the coins their helpers earned, or the daily gift that
-- waits. An event message then only goes out for an event within ComeBackRules.EVENT_WITHIN of the leave, and Suds's
-- ask names the daily gift too, only where this server has both texts and the key. ComeBackRules, NotifyService (own
-- queue CleanACat_DailyQueue), NotifyAskRules.bubble. No save field, no remote change.
return { default = "off" }
