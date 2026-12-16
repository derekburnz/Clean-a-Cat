--!strict
-- windowSteady (issue 3280, Derek's phone test on dev 2026-12-16: the group rewards, Advent and Settings windows
-- "resizing" while open): a window is placed at its settled size while it still pops in (Motion.popIn), and a window
-- that draws itself again while open (a toggle, a claim) keeps the heights placement gave its lists in the same frame
-- (UI/Window). Client only. Off by default.
return { default = "off" }
