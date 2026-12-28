--!strict
-- LegendPillRules (issue 3513, switch legendPolish): where the parts of one Index legend pill sit (UI/LegendPill) and
-- how far its bar fills. Pure, so the specs can check it without Roblox. Sizes are design px inside the pill.
local LegendPillRules = {}

LegendPillRules.FLAG = "legendPolish"
LegendPillRules.LEFT = 15 -- the name and bar start right of the colour strip
LegendPillRules.RIGHT = 6 -- room at the pill's right end
LegendPillRules.ALERT = 20 -- the red "!" on the second line, before the bar (issue 5014: in the corner it hid the name's end)
LegendPillRules.ALERT_GAP = 5 -- between the "!" and the bar
LegendPillRules.BAR_GAP = 6 -- between the bar and the count
LegendPillRules.BAR_LEAST = 18 -- a bar shorter than this is left out (the count still shows)
LegendPillRules.BAR_TALL = 8
LegendPillRules.NAME_TALL = 22
LegendPillRules.COUNT_TALL = 20

export type Box = { x: number, y: number, w: number, h: number }
export type Layout = { strip: Box, name: Box, bar: Box, count: Box, alert: Box }

-- The room across the name has: the pill less the strip and the right end.
function LegendPillRules.nameRoom(width: number): number
	return math.max(0, width - LegendPillRules.LEFT - LegendPillRules.RIGHT)
end

-- (tinyPhone, issue 4438) Where a name `wide` px wide sits: its usual place, or, when that cuts it (the smallest phone's
-- "Uncommon"), up to the strip and the pill's edge. Returns its left and its room.
LegendPillRules.TIGHT_LEFT = 13
LegendPillRules.TIGHT_RIGHT = 2
function LegendPillRules.namePlace(width: number, wide: number): (number, number)
	local room = LegendPillRules.nameRoom(width)
	if wide <= room then
		return LegendPillRules.LEFT, room
	end
	return LegendPillRules.TIGHT_LEFT,
		math.max(0, width - LegendPillRules.TIGHT_LEFT - LegendPillRules.TIGHT_RIGHT)
end

-- The parts of a pill `width` by `height`, with a count `countWide` px wide as drawn: the strip down the left, the
-- name on the top line, the bar and the count on the second. With `alert` the "!" stands before the bar. A pill too
-- narrow for a useful bar gets a bar of width 0.
function LegendPillRules.layout(
	width: number,
	height: number,
	countWide: number,
	alert: boolean?
): Layout
	local lines = LegendPillRules.NAME_TALL + LegendPillRules.COUNT_TALL
	local top = math.max(0, (height - lines) // 2)
	local countW = math.ceil(countWide * 1.1) + 2
	local countX = width - LegendPillRules.RIGHT - countW
	local barX = LegendPillRules.LEFT
	if alert then
		barX += LegendPillRules.ALERT + LegendPillRules.ALERT_GAP
	end
	local barW = countX - LegendPillRules.BAR_GAP - barX
	if barW < LegendPillRules.BAR_LEAST then
		barW = 0
	end
	local second = top + LegendPillRules.NAME_TALL
	return {
		strip = { x = 6, y = 7, w = 5, h = math.max(0, height - 14) },
		name = {
			x = LegendPillRules.LEFT,
			y = top,
			w = LegendPillRules.nameRoom(width),
			h = LegendPillRules.NAME_TALL,
		},
		bar = {
			x = barX,
			y = second + (LegendPillRules.COUNT_TALL - LegendPillRules.BAR_TALL) // 2,
			w = barW,
			h = LegendPillRules.BAR_TALL,
		},
		count = { x = countX, y = second, w = countW, h = LegendPillRules.COUNT_TALL },
		alert = {
			x = LegendPillRules.LEFT,
			y = second + (LegendPillRules.COUNT_TALL - LegendPillRules.ALERT) // 2,
			w = LegendPillRules.ALERT,
			h = LegendPillRules.ALERT,
		},
	}
end

-- The bar's filled share for `share` found (0 to 1): a found cat or more always shows a sliver a round end can draw.
function LegendPillRules.fillShare(share: number): number
	if share <= 0 then
		return 0
	end
	return math.clamp(share, 0.08, 1)
end

return LegendPillRules
