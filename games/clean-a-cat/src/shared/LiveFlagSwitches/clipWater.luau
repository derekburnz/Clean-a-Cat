--!strict
-- clipWater: (issue 2599, Derek 2026-12-09: "make the water there during this minigame just more transparent so it
-- still feels like their in the tub just can see well") in the claw close-up the tub water stays as a light see-
-- through tint (ClawSnipRules.CLIP_WATER) instead of vanishing or staying 70 percent see-through; foam and bubbles
-- still go (Controllers/ScrubController.seeThroughWater). Client only.
return { default = "off" }
