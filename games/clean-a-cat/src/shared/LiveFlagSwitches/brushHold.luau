--!strict
-- brushHold: (issue 4728) a press still held as the wash moves on to the brush goes straight on as brushing, with no
-- lift and no new press: from the rinse, from the last claw, from the kitten's scrub. The brush is in the hand at once,
-- the bar opens at 0 and only movement made after that fills it. Rules in Shared/BrushHoldRules, read by
-- ScrubController (brushOpens, onPointer). Client only; the strokes the server counts are as they were.
return { default = "off" }
