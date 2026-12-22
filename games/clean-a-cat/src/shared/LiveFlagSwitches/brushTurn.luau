--!strict
-- brushTurn: (issue 4020, Derek 2026-12-22: "make cat turn while brushing also") half way through the brush the cat
-- turns half way round once, so his back and tail are brushed too; he turns back to the front as he shakes at the end
-- of the step. Needs washSides and washMeter (the other steps turn the same way). Rules in shared/WashSidesRules
-- (BRUSH_FLAG, BRUSH_TURN); read by client/Controllers/ScrubController (turnSide). Off: the brush keeps the front.
-- Go-live: docs/growth/go-live/brushTurn.md.
return { default = "off" }
