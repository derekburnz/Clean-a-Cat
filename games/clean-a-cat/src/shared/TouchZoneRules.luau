--!strict
-- TouchZoneRules: where Roblox's own touch controls sit on a touch screen, and whether a card covers them (switch
-- recapClear, issue 1813; Sync-Agent's fresh save run of 2026-12-05 at 667 x 375: the thumbstick and the jump button
-- sat over the recap card's lower corners and hid the "Common" and "New!" chips under the cat's picture).
--
-- The zones are the ones the UI gate checks buttons against (tools/cloudcheck/uigate-checks.mjs): the thumbstick at
-- the bottom left; the jump button 70 px at (W - 95, H - 90) on a small screen (short side 500 or less), else 120 px
-- at (W - 170, H - 210), as PlayerModule places them. Everything is in real screen px from the screen's top left
-- corner (Roblox's top bar included). Pure, so tests/specs/TouchZoneRules.spec.luau covers it.
local TouchZoneRules = {}

TouchZoneRules.RECAP_FLAG = "recapClear"
TouchZoneRules.SMALL_SIDE = 500 -- a screen whose short side is at most this is "small"
TouchZoneRules.SLACK = 6 -- px a card may reach into a zone before it counts as covering it

export type Rect = { x1: number, y1: number, x2: number, y2: number }

-- The thumbstick's and the jump button's zones on a `width` x `height` screen.
function TouchZoneRules.zones(width: number, height: number): { Rect }
	local small = math.min(width, height) <= TouchZoneRules.SMALL_SIDE
	local stick: Rect = {
		x1 = 0,
		y1 = height - (if small then 180 else 230),
		x2 = 200,
		y2 = height,
	}
	local jump: Rect = if small
		then { x1 = width - 95, y1 = height - 90, x2 = width - 25, y2 = height - 20 }
		else { x1 = width - 170, y1 = height - 210, x2 = width - 50, y2 = height - 90 }
	return { stick, jump }
end

-- True when the card at (`x`, `y`), `w` wide and `h` high, reaches more than SLACK px into a zone both ways.
function TouchZoneRules.covers(
	x: number,
	y: number,
	w: number,
	h: number,
	width: number,
	height: number
): boolean
	if w <= 0 or h <= 0 or width <= 0 or height <= 0 then
		return false
	end
	for _, zone in TouchZoneRules.zones(width, height) do
		local across = math.min(x + w, zone.x2) - math.max(x, zone.x1)
		local down = math.min(y + h, zone.y2) - math.max(y, zone.y1)
		if across > TouchZoneRules.SLACK and down > TouchZoneRules.SLACK then
			return true
		end
	end
	return false
end

return TouchZoneRules
