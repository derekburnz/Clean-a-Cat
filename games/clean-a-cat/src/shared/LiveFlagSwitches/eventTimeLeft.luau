--!strict
-- eventTimeLeft (issue 2572, Derek 2026-12-09: "make sure the things like the "big tips" is clear that its a day/event
-- going on its hard to tell maybe add a small timer/time left on it"): with eventIcons' bare day event line, a small
-- live countdown in soft gold sits under the short name ("Big Tips" over "2h 14m left"; "Soon" over "in 4m" in a
-- gap), and the tap card says "Today's event" over the name and "Ends at 4:00 PM" under the time left. Honest timer
-- from the server's end time, calm colours, no pulse. Read by UI/DayBanner (DayViewRules.timeLeft, kicker). Client
-- only. Its go-live line is docs/growth/go-live/eventTimeLeft.md.
return { default = "off" }
