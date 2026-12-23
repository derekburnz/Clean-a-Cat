--!strict
-- buildNow: (issue 4023, Derek 2026-12-22: "make the in progress builds more obvious") a build in progress is plain to
-- see in the Build window: the strip at its top shows each running build as a wide card that is itself a thick
-- progress bar (picture with a hammer badge, name, the time left in big digits, filling in pink), the build's own row
-- shows "Building" beside the hammer and the same bar where its button was, and the Spa Level card marks the piece
-- being built. A tick changes only the bars and words, never the whole window (BuildNowRules, UI/BuildNow,
-- UI/HUD/BuildTracker, UI/BuildWindow; needs buildPin for the strip); client only; off by default
return { default = "off" }
