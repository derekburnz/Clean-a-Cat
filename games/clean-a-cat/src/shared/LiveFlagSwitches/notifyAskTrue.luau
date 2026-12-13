--!strict
-- notifyAskTrue (issue 3060): Suds's notification ask under notifyAsk3 promises only the build done ding ("A ding
-- when your build is done.") instead of events and daily news, which the game does not send yet. Read by
-- NotifyAskRules.bubble. Go-live line: docs/growth/go-live/notifyAskTrue.md.
return { default = "off" }
