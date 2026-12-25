--!strict
-- askAfter3 (issue 4577, Derek 2026-12-25: "Don't ask for reminder popup (turn on noti's) within first 3 minutes"): no
-- notification ask, whichever of eventAsk, notifyAsk3 and notifyAsk picks it, is due before 3:00 of this visit, for new
-- and returning players, and it waits 30 s after the group tile first came on screen. NotifyAskRules, NotifyAskService,
-- NotifyAskController. First session change, so off by default. Go-live line: docs/growth/go-live/askAfter3.md.
return { default = "off" }
