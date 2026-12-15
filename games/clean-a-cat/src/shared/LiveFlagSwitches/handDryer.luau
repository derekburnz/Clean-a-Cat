--!strict
-- handDryer: (issue 3177, Derek 2026-12-15: bring the Blow Dryer back) the wash has its dry step again where the Blow
-- Dryer station is out of the game (tubBuilds and dirtLevels, the dev state): after the brush the hand Blow Dryer
-- (CleanACat_Tool_Dryer) comes up beside the cat in the tub and blows him dry for the dry's seconds (1 s with
-- washNoWait, else 2.5 s) with the dryer's hum and, with dryEffects, its air; with recapDryWord the recap's first row
-- then says "Washed and dried". No build, price or pay, never for the opening's kitten, and a built station dries as
-- before. Looks only on the player's device (Shared.DryStepRules, client Spa/HandDryer, ScrubController.dryThenBows);
-- nothing sent or saved. Off by default.
return { default = "off" }
