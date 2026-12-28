--!strict
-- BrushHoldRules (switch brushHold, issue 4728; Derek 2026-12-27: "when minigame switches to brush it makes you let go
-- and re hold down left click unlike the brushing off dirt, to foaming, to rinsing off transitions where no need to let
-- go its smooth"): a press still held when the brush step opens goes straight on as brushing. washFinal (issue 3214)
-- had turned such a press away, because a rinse drag once filled 85% of the brush bar before the player saw the step.
-- That stays fixed another way: the stroke starts over as the step opens, so only movement made after that counts, and
-- a held drag is one swipe (WashFinalRules.strokeTravel), so it fills the bar slowly from 0. Client only; the strokes
-- the server counts, and their pace, are as they were. Read by ScrubController (brushOpens, onPointer).
--
--   BrushHoldRules.counts(on, fresh) -> boolean          may brushing on this press count? `fresh` is washFinal's answer
--   BrushHoldRules.opens(was, now) -> boolean            did the brush step start taking input with this look?
local BrushHoldRules = {}

BrushHoldRules.FLAG = "brushHold"

function BrushHoldRules.counts(on: boolean, fresh: boolean): boolean
	return on or fresh
end

function BrushHoldRules.opens(was: boolean, now: boolean): boolean
	return now and not was
end

return table.freeze(BrushHoldRules)
