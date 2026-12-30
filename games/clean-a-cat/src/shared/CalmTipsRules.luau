--!strict
-- CalmTipsRules (switch calmTips, issue 5341): the wash steps show no yellow marks, and the one tip, the show-how
-- finger (UI/HUD/ShowHow), waits for WAIT seconds with no progress: the step's bar rose, a claw was cut, a bow was
-- picked up or a new step began. Rubbing the wrong place is no progress, so the finger shows with a finger down too.
-- The marks are left out where each is drawn: Spa/SideSpots, BowGuide, BowTable, BowFront, PhotoTap and PickTool,
-- Effects/ClawGlow and ScrubController. Pure.
local CalmTipsRules = {}

CalmTipsRules.FLAG = "calmTips"
CalmTipsRules.WAIT = 5 -- seconds
CalmTipsRules.WHITE_FLAG = "calmFinger" -- (issue 5362) the finger is white, and the dry's shows the dryer

-- When the player last got further, after the bar went from `was` to `fill` at `now`.
function CalmTipsRules.gainAt(gainAt: number, was: number, fill: number, now: number): number
	return if fill > was then now else gainAt
end

function CalmTipsRules.due(waited: number): boolean
	return waited >= CalmTipsRules.WAIT -- false for NaN
end

CalmTipsRules.DRYER = "ShopToolDryerL2" -- (issue 5385) a hand dryer, as in the hand; the step's own is the salon's stand
CalmTipsRules.LEAN = Vector2.new(1, 1).Unit -- (issue 5385) which way the finger lies from a claw: down and right
CalmTipsRules.LEAN_TURN = 45 -- degrees: the arrow's picture points left, so this points it up and left

-- Does the finger lean: the white arrow at a claw, where the clippers stand right under it.
function CalmTipsRules.leans(claw: boolean, white: boolean, arrow: boolean): boolean
	return claw and white and arrow
end

-- The Icons name the finger is drawn with: the paw with handPicture, else the arrow, white with calmFinger.
function CalmTipsRules.hand(paw: boolean, white: boolean): string
	if paw then
		return "Hand"
	end
	return if white then "PointerWhite" else "Pointer"
end

-- The tool's picture beside the finger: the dryer's while the cat is dried, else the step's own.
function CalmTipsRules.tool(icon: string?, dryer: string, drying: boolean, on: boolean): string?
	return if on and drying and icon ~= nil then dryer else icon
end

return table.freeze(CalmTipsRules)
