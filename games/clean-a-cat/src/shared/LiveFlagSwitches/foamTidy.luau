--!strict
-- foamTidy: (issue 2599, Derek 2026-12-09: "make the foam bubbles a little smaller" and "the water gun actually clears
-- better") the foam coat clumps and bubbles are 0.8 as big (a little closer together), the shower spray reaches wider
-- (RinseRules.TIDY_REACH) at a set pace (TIDY_SOAK, about 2 s a side) and washes off the clumps nearest where it hits
-- first (Effects/FoamCoat, Controllers/ScrubController.rinseAt). Client only; with foamCoat, rinseSlow and rinseLocal.
return { default = "off" }
