--!strict
-- goalTapAll (issue 2495, Derek 2026-12-09: "sometimes when clicking on the goal (its missing the go button also for
-- some) it bugs me out depending on where I am standing"): the Next goal card is one tap on every goal and never lets
-- a click through to the world behind it, and the small Go button shows on every goal, the Getting Started ones too
-- (UI/HUD/QuestTracker). A helper's cat not yet started shows no empty bar, and worker bars draw only within 32 studs
-- (Effects/WorkerBar). Client only; first session; off by default.
return { default = "off" }
