--!strict
-- buildOne: (issue 4141, Derek 2026-12-23: "the having 2 build lines and finish liunes seems a bit weird just onl;y
-- use the top one and and make the finish bar the full thing (like how the building in progress bar shows)") in the
-- Build window only the strip at the top carries a build's progress bar and its finish tap. A running build's row and
-- the Spa Level card keep the hammer and "Building" with no second bar; a ready build's row shows a tick and "Ready"
-- with no Finish button; the strip's ready bar is as wide as a running build's card (BuildOneRules, UI/BuildNow,
-- UI/HUD/BuildTracker, UI/BuildWindow; needs buildNow and buildPin); client only; off by default
return { default = "off" }
