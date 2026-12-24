--!strict
-- barsMove: (issue 4183; Derek 2026-12-23: "the lower tier cats don't seem to move at all") a heart bar that would end
-- within 15 s of another no longer starts late and stands full: it starts now and is that much longer, ending at the
-- same moment (HeartRules.spreadLasts, SpaService.barStart and tickHearts). Needs barSpacing and barSpread on.
return { default = "off" }
