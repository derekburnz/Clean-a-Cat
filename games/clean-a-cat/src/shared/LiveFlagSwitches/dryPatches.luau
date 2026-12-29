--!strict
-- dryPatches: (issue 5186; Derek, 2026-12-29: "make the blow dryer one more interactive so that you have to dry off
-- parts of cat that are wet to increase progress bar faster") in the player's own blow dry damp patches lie on the
-- cat, the dryer dries the ones near it quickly and the rest of that side slowly, a dot marks a damp place the air is
-- not on, and he turns to the next damp side until he is dry all round. A new save's first cats
-- (WashThoroughRules.SHORT_CATS) dry as before. Needs handDryer, dryHold and drySlow. Client only, nothing sent or
-- saved. Read by Controllers/ScrubController (Shared.DryPatchRules, Spa/DryPatches)
return { default = "off" }
