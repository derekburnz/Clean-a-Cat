--!strict
-- drySlow (issue 3495; Derek, 2026-12-17: "the blow dryer mini game is too fast"): with handDryer and dryHold, the
-- player's dry takes DryStepRules.SLOW_HOLD_SECONDS (was 1.5), the brush leaves the coat damp and the coat dries as
-- the bar fills, soft puffs while it blows, the dryer wobbles in the hand, a sparkle and a happy shake when dry, and
-- the dryer only helps after DryStepRules.SLOW_HELP_AFTER idle seconds. A look on the player's device: nothing sent
-- or saved. Read by Controllers/ScrubController and Spa/HandDryer (Shared.DryStepRules).
return { default = "off" }
