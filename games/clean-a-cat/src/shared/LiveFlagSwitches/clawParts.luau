--!strict
-- clawParts (issue 4598): the claw step marks its claws with ordinary parts (nails, and a yellow part on the next
-- claw) and makes no HandleAdornment. The nails' old drawing (switch clawNails, AdornShading.XRayShaded) is reported
-- to turn iPhone and iPad screens pink and lock them up. Read by client/Effects/ClawGlow and ScrubController.
return { default = "off" }
