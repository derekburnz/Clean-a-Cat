--!strict
-- dryHold (issue 3327; Derek, 2026-12-16: "the blow drying should be a step the player does"): with handDryer, the
-- dry after the brush is the player's: the hand Blow Dryer waits beside the cat, a Dry bar shows, and a press held on
-- or near the cat blows him dry in DryStepRules.HOLD_SECONDS (the dryer follows the press, hum and air only while it
-- blows). With no press for DryStepRules.HELP_AFTER seconds it dries him by itself, so a wash never waits. Like the
-- claws and the perfume it is a look on the player's device: nothing sent or saved, the server pays as before.
-- Read by Controllers/ScrubController and Spa/HandDryer (Shared.DryStepRules).
return { default = "off" }
