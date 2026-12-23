--!strict
-- eventDing: the event start message (eventNotify) is for the events players really see (issue 4028, Derek 2026-12-16:
-- "ask players to turn on notifications for next event in the game"). eventNotify read only the parked live events
-- list (liveEvents), so no message was ever queued. On: a player who saw the event ask and leaves is sent one message
-- when the next day event (dayEvents) or dated event (Winter Bells) starts, one a day, only while that event runs; a
-- message no server was open to send moves to a later event for two days. Off: only the live events list, and the
-- event ask (eventAsk) is not offered while that is off. NotifyRules.eventPick, NotifyService, DayService.nextStart.
-- Off by default. Go-live line: docs/growth/go-live/eventDing.md.
return { default = "off" }
