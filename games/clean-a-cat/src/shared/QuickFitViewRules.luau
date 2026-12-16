--!strict
-- QuickFitViewRules: the quick menu on the left stays above a phone's thumbstick (switch thumbClear, issue 3240; found
-- by the all menus pass, issue 3223: on a Galaxy A06, 705 x 338, the menu's second line came down into the
-- thumbstick's zone, more so with the Starter button, so a thumb on the stick could open a menu).
--
-- The zone is the one the UI gate's thumbs check and ShowHowRules.touchZones use: the bottom left of the screen, 200
-- px wide, 180 px tall on a small screen (short side 500 or less), else 230. A line of buttons must end CLEAR px
-- above it. Buttons never shrink under the 44 px tap, so where fewer lines fit than the menu has, the buttons go more
-- to a line (one line on an A06). If that line would run into the coins at the right, the menu keeps its usual lines
-- and each line that does not fit starts to the right of the zone instead. Pure, so
-- tests/specs/QuickFitViewRules.spec.luau covers it; HUD/SideButtons uses it.
local QuickFitViewRules = {}

QuickFitViewRules.FLAG = "thumbClear"
QuickFitViewRules.CLEAR = 8 -- real px kept between a button and the zone
QuickFitViewRules.ZONE_WIDE = 200 -- real px from the screen's left edge
QuickFitViewRules.ZONE_TALL_SMALL = 180 -- real px up from the bottom, short side 500 or less
QuickFitViewRules.ZONE_TALL = 230
QuickFitViewRules.SMALL_BELOW = 500

-- The zone's top in px down from the top of `area` (the screen, or the screen under the top bar: the same space the
-- menu's own top is given in).
function QuickFitViewRules.zoneTop(area: Vector2): number
	local tall = if math.min(area.X, area.Y) <= QuickFitViewRules.SMALL_BELOW
		then QuickFitViewRules.ZONE_TALL_SMALL
		else QuickFitViewRules.ZONE_TALL
	return area.Y - tall
end

-- How many lines of buttons `size` px tall, `gap` px apart, end CLEAR above the zone when the first starts at `top`.
-- Never under 1: the first line always stays.
function QuickFitViewRules.linesFit(top: number, size: number, gap: number, zoneTop: number): number
	if size <= 0 then
		return 1
	end
	local room = zoneTop - QuickFitViewRules.CLEAR - top
	return math.max(1, math.floor((room + gap) / (size + gap)))
end

-- Buttons a line so `count` buttons take at most `fit` lines: `usual` when they already do.
function QuickFitViewRules.across(count: number, usual: number, fit: number): number
	if usual < 1 or fit < 1 or count <= usual * fit then
		return math.max(usual, 1)
	end
	return math.ceil(count / fit)
end

-- Whether a line `wide` px across starting at `left` runs past `limit` (the coins' left side), so the menu must keep
-- its usual lines and step the low ones aside.
function QuickFitViewRules.tooWide(left: number, wide: number, limit: number): boolean
	return left + wide > limit
end

-- Px a line that does not fit above the zone starts to the right of the menu's own left edge `left`, so its first
-- button is CLEAR past the zone's right side. 0 when the menu already starts there.
function QuickFitViewRules.indent(left: number): number
	return math.max(0, QuickFitViewRules.ZONE_WIDE + QuickFitViewRules.CLEAR - left)
end

return table.freeze(QuickFitViewRules)
