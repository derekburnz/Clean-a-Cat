--!strict
-- pressHand (issue 2597, Derek 2026-12-09): while washing, a pointer resting on the cat with the step's tool and nothing
-- pressed gets a small hand pressing down there ("hold to clean"); it goes on any press. Mouse hover on desktop, the
-- spot a finger lifted on a phone. Read by UI/HUD/PressHint and ScrubController (restingOnCat). Client only.
return { default = "off" }
