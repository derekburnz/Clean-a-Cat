--!strict
-- CalmTipsRules (switch calmTips, issue 5341): the wash steps show no yellow marks, and the one tip, the show-how
-- finger (UI/HUD/ShowHow), waits for WAIT seconds with no progress: the step's bar rose, a claw was cut, a bow was
-- picked up or a new step began. Rubbing the wrong place is no progress, so the finger shows with a finger down too.
-- The marks are left out where each is drawn: Spa/SideSpots, BowGuide, BowTable, BowFront, PhotoTap and PickTool,
-- Effects/ClawGlow and ScrubController. Pure.
local CalmTipsRules = {}

CalmTipsRules.FLAG = "calmTips"
CalmTipsRules.WAIT = 5 -- seconds

-- When the player last got further, after the bar went from `was` to `fill` at `now`.
function CalmTipsRules.gainAt(gainAt: number, was: number, fill: number, now: number): number
	return if fill > was then now else gainAt
end

function CalmTipsRules.due(waited: number): boolean
	return waited >= CalmTipsRules.WAIT -- false for NaN
end

return table.freeze(CalmTipsRules)
