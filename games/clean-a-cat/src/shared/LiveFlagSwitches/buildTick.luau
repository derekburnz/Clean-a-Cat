--!strict
-- buildTick (issue 4031, Derek 2026-12-16: "lots of the menus seem to get more laggy overtime"): while a build runs and
-- the Build window is open, its next second changes only the countdown words of the rows on the tab shown. Before, the
-- rows of the tabs that are not up read as missing and the whole window was drawn again every second (about 700
-- pieces a second on a phone). Client only, read by UI/BuildWindow.
return { default = "off" }
