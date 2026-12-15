--!strict
-- kidWords: (issue 3146, Derek 2026-12-15) each wash step's line is one short word beside its tool picture (Scrub!,
-- Foam!, Rinse!, Brush!, Clip!, Bow!, Spray!, Photo!) with no step count in front, the show-how finger's words stop
-- repeating it, the perfume step gets a press and hold finger with the bottle, and a player's first 3 washes hint
-- after 1.5 s with no progress (KidWordsRules; UI/HUD, UI/HUD/ShowHow, ScrubController.hintSpot). Off: as before.
return { default = "off" }
