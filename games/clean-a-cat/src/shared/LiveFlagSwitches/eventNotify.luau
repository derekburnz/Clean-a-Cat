--!strict
-- eventNotify (issue 3407, Derek 2026-12-16): a player who saw Suds's event ask (eventAsk) and leaves is sent one
-- "A new event is starting" notification when the next live event starts (an hour of grace, once a day, the
-- event_next string in NotifyRules.EVENT_MESSAGE_IDS). Roblox delivers it only to players who opted in. Needs
-- liveEvents (the event list) and the notification key. NotifyService (sender), EventService.nextStarting,
-- NotifyRules. Off by default. Go-live line: docs/growth/go-live/eventNotify.md.
return { default = "off" }
