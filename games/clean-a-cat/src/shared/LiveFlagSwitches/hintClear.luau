--!strict
-- hintClear: (issue 3706, live bug hunt 2026-12-20: "Take the cat" sat on the jump button, the Helpers and Pets buttons
-- and the starter ad's price) a show-how hint's words never sit on a HUD button or a touch control: every shown HUD
-- button is a zone too, and the words move to the nearest clear spot (ShowHowRules.clearAll, UI/HUD/ShowHow); client
-- only; off by default
return { default = "off" }
