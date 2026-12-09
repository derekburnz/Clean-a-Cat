--!strict
-- pauseSummary: the full screen summary behind Roblox's Escape menu (issue 2539): an opaque backdrop over the whole
-- screen and top bar strip with our HUD hidden, a "This visit" card and a "Next time" card (window cats' tips while
-- away, tomorrow's gift, gift days, the next quest) in the strips beside Roblox's menu, gone the moment the menu
-- closes. Replaces leaveScreen and the leave lines while on. PauseSummaryRules, UI/PauseSummary and
-- LeaveLinesController read it.
return { default = "off" }
