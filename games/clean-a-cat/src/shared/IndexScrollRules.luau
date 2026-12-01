--!strict
-- IndexScrollRules: how tall the Cat Index's grid may be before it scrolls (issue 1459, switch indexScroll). With 30
-- cats (moreCats) the "All" page is five rows, taller than a phone: the card ran off the bottom of the screen and the
-- rows past it could not be reached but through the rarity tabs. With the switch on the grid sits in a scrolling list
-- that is never taller than the room left under Roblox's top bar and the coin pill.
-- Pure numbers, all in design px (before the window's UIScale), so the spec can check them without a screen.
local IndexScrollRules = {}

IndexScrollRules.FLAG = "indexScroll"
IndexScrollRules.TOPBAR = 58 -- real px of Roblox's top bar
IndexScrollRules.EDGE = 6 -- real px kept clear above and below the window
IndexScrollRules.PILL = 56 -- the coin pill under the top bar: the window's X stays below it (issue 873)
IndexScrollRules.OVERHANG = 20 -- the X stands this far above the card (Window)

-- How many cards a row of the grid holds: UIGridLayout's own rule, never under 1.
function IndexScrollRules.columns(width: number, cellW: number, gapX: number): number
	if cellW + gapX <= 0 then
		return 1
	end
	return math.max(1, math.floor((width + gapX) / (cellW + gapX) + 1e-6))
end

-- The height of `count` cards laid out `columns` to a row, with `padTop` and `padBottom` round them.
function IndexScrollRules.total(
	count: number,
	columns: number,
	cellH: number,
	gapY: number,
	padTop: number,
	padBottom: number
): number
	local rows = math.ceil(math.max(count, 0) / math.max(columns, 1))
	if rows == 0 then
		return padTop + padBottom
	end
	return padTop + rows * cellH + (rows - 1) * gapY + padBottom
end

-- The room for the grid on a screen `screenH` high at window scale `scale`, once the top bar, the coin pill, the X's
-- overhang and `chrome` (the window's own band, tabs and padding) are taken away.
function IndexScrollRules.room(screenH: number, scale: number, chrome: number): number
	local k = if scale > 0 then scale else 1
	return screenH
		- (IndexScrollRules.TOPBAR + IndexScrollRules.EDGE) / k
		- IndexScrollRules.PILL
		- IndexScrollRules.OVERHANG
		- chrome
end

-- What the list shows of a grid `total` high: all of it when it fits in `room`, else `room` (never under `floor`,
-- one whole row), and whether it then scrolls.
function IndexScrollRules.shown(total: number, room: number, floor: number): (number, boolean)
	local most = math.max(room, floor)
	if total <= most then
		return total, false
	end
	return most, true
end

return IndexScrollRules
