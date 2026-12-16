--!strict
-- eventAsk (Derek 2026-12-16): Suds's one notification ask comes between minute 1 and 3 of a session (due at 1:00, shown
-- at the first calm moment by the ask queue), worded "A ding when the next event starts.", once a save, only where Roblox
-- would prompt (never for anyone already opted in), and only where the server can send the event message
-- (NotifyRules.EVENT_MESSAGE_IDS). Builds on notifyAsk3's bubble and queue; a tap on its button alone opens Roblox's
-- prompt. NotifyAskRules, NotifyAskService, NotifyAskController. First session change, so off by default. Go-live line:
-- docs/growth/go-live/eventAsk.md.
return { default = "off" }
