--!strict
-- clawTap (issue 3354; Derek on dev, 2026-12-16: "can hold for nails instead of it should be tapping spots to trim
-- not just hold and swipe across"): in the claw step a held finger or mouse sliding over the claws snips nothing
-- (washTrim's slide, issue 3192, is skipped): each claw is trimmed by its own tap or click, or R2 on a controller. A
-- tap near a claw still counts (stepsFinish) and a tap while the camera eases in still snips the nearest claw
-- (washFinal), so it is no harder to hit. Client only. Read by Controllers/ScrubController.slide.
return { default = "off" }
