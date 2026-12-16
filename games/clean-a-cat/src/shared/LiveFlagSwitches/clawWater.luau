--!strict
-- clawWater (issue 3224; Derek on dev, 2026-12-15: "the minigame nail clipping can't really properly see nails make
-- the water more transparent"): in the claw close-up the tub's water is a light tint (ClawSnipRules.CLAW_WATER, 85
-- percent see-through) instead of the 60 percent solid blue that blueWater's cap left there, so the claws show
-- through it. Every other wash step keeps the blue water. Needs clipWater (the close-up's own water ask). Read by
-- ClawSnipRules.waterSeeThrough. Look only, client only: no remote, nothing saved.
return { default = "off" }
