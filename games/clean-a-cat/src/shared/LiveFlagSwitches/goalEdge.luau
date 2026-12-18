--!strict
-- goalEdge (issue 3531): the Next goal card under the coins ends at the coin pill's right edge on every screen, not
-- pulled in on big screens or out past it on phones. Read by UI/HUD/QuestTracker (redraw). Its go-live line is
-- docs/growth/go-live/goalEdge.md.
return { default = "off" }
