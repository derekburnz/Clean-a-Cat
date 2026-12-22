--!strict
-- dayStart (issue 3948, Derek 2026-12-22: "maybe a little quick banner middle top of screen when new event starts
-- becaues i ddin't really notice it makes it not 2 annoying but noticable"): when a day event starts, a white banner
-- with its picture, "Lucky Day started!" and what it does slides in at the top middle for 5 seconds, with one soft
-- chime, in place of the small "started!" words. It takes no taps. One that comes during a wash, a window or a reward
-- card shows after it, 3 minutes later at most. Needs dayEvents and dayTheme or eventIcons. Read by UI/DayBanner
-- (draws UI/DayStart) and UI/init. Client only. Its go-live line is docs/growth/go-live/dayStart.md.
return { default = "off" }
