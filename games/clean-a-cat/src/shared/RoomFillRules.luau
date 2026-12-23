--!strict
-- RoomFillRules (issue 3646, switch roomFill): how a list of rows spreads over a box taller than the rows, so a
-- window shows no big empty band under its last row (Derek 2026-12-19: "menus like the daily reward menu show a bunch
-- of empty space and it looks weird"). The room left is shared evenly above, between and below the rows (an empty
-- note, one row, sits in the middle), each share no more than a row is tall. Pure, so
-- tests/specs/RoomFillRules.spec.luau covers it.
local RoomFillRules = {}

RoomFillRules.FLAG = "roomFill"
RoomFillRules.LEAST = 8 -- design px: less room than this left under the rows is not worth spreading
RoomFillRules.MOST_GAP = 200 -- design px: no share grows past this, however few the rows

-- The design px added above the first row and to each gap between rows, for `rows` rows of `rowH` design px on
-- average with `slack` design px of the box left under them. 0 when there is nothing to spread.
function RoomFillRules.gap(slack: number, rows: number, rowH: number): number
	if rows < 1 or slack ~= slack or slack < RoomFillRules.LEAST then
		return 0
	end
	local share = slack / (rows + 1)
	local most = math.min(RoomFillRules.MOST_GAP, math.max(2 * rowH, 0))
	return math.max(0, math.floor(math.min(share, most)))
end

RoomFillRules.MOST_ZOOM = 1.5 -- a grid's cells grow at most this much
-- (looksOwned, issue 3921) or this much, in a grid that asks for it (RoomFill.MOST_ATTR): one row of owned looks in the
-- Pets tab's tall frame left a blank band over and under it on a tablet
RoomFillRules.FEW_ZOOM = 1.8

-- How much larger a grid of `count` cells (`cellW` by `cellH` design px, `gap` between) is drawn so its rows fill a
-- box `boxW` by `boxH` design px (less `pads`, the grid's own room above and below), from 1 to `most` (MOST_ZOOM) in
-- steps of a twentieth: the largest whose rows, at the columns the narrower grid then has, still fit the box. 1 when no
-- larger one fits. Fewer looks in a tab show bigger, the way the Daily tab's cards grew (tabFill).
function RoomFillRules.gridZoom(
	count: number,
	boxW: number,
	boxH: number,
	cellW: number,
	cellH: number,
	gap: number,
	pads: number,
	most: number?
): number
	if count < 1 or cellW <= 0 or cellH <= 0 or boxW <= 0 or boxH <= 0 then
		return 1
	end
	local function height(zoom: number): number
		local across = math.max(1, math.floor((boxW / zoom + gap) / (cellW + gap)))
		local rows = math.ceil(count / across)
		return (rows * cellH + (rows - 1) * gap + pads) * zoom
	end
	if height(1) > boxH then
		return 1
	end
	local steps = math.floor(((most or RoomFillRules.MOST_ZOOM) - 1) * 20 + 0.5)
	for step = steps, 1, -1 do
		local zoom = 1 + step / 20
		if height(zoom) <= boxH then
			return zoom
		end
	end
	return 1
end

-- The size of an empty note's picture, design px: three quarters of the room (wide and tall), between `least` and
-- `most`.
function RoomFillRules.notePicture(
	roomW: number,
	roomH: number,
	least: number,
	most: number
): number
	local side = math.min(roomW, roomH) * 0.75
	if side ~= side then
		return least
	end
	return math.floor(math.clamp(side, least, most))
end

return RoomFillRules
