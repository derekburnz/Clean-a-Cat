--!strict
-- tapRub: (issue 5169) a tap on the cat in the scrub, the foam and the brush counts as a short rub, where only a drag
-- did anything before, and the hold to clean hand rubs in those steps instead of pressing in place. A player who rubs
-- washes as before. Rules in Shared/TapRubRules, read by ScrubController (tapped) and UI/HUD/PressHint. Client only.
return { default = "off" }
