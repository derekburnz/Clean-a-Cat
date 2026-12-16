--!strict
-- clawPick (issue 3324; Derek on dev, 2026-12-16: "the nails still can't really be seen through water and should only
-- highlight one at time but show all of them"): in the claw step every claw still to clip is drawn over the water as
-- a pale pointed claw with a thin brown edge, and only the next claw to clip is yellow and pulses; the close-up's
-- water is a lighter tint still (ClawSnipRules.PICK_WATER). Works with or without clawGlow. Look only, client only.
-- Read by Effects/ClawGlow (through Controllers/EffectsController) and ClawSnipRules.waterSeeThrough.
return { default = "off" }
