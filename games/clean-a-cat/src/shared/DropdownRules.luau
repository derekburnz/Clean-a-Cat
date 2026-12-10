--!strict
-- DropdownRules: the pure rules behind UI/Dropdown (issue 2716, switch settingsDropdowns), the shared pick-one menu:
-- one button that shows the picked option in words with a small picture, and a tap opens the list of options.
--
--   DropdownRules.MAX_ROWS                     options the list shows before it scrolls
--   DropdownRules.ROW                          design px: one option, 44 real px at the smallest scale (0.75)
--   DropdownRules.GAP                          design px between two options
--   DropdownRules.LIST_WIDTH                   design px: the least width of the open list
--   DropdownRules.rowsShown(count, space?)     whole options the list shows (MAX_ROWS at most, fewer if space is short)
--   DropdownRules.listHeight(count, space?)    the open list's height in design px (scrolls past what it shows)
--   DropdownRules.scrollTo(count, index, shown?)   design px the list scrolls down so that option shows
--   DropdownRules.place(top, height, listH, room)
--                                              where the list opens: below the button when it fits, else above when
--                                              that fits, else on the side with more room, clamped into the room.
--                                              Returns (y, up): the list's top in the same design px as `top`
--   DropdownRules.picked(options, id)          the option with that id, else the first, else nil
local DropdownRules = {}

export type Option = { id: string, text: string, icon: string?, iconScale: number? }

DropdownRules.MAX_ROWS = 5
DropdownRules.ROW = 59
DropdownRules.GAP = 6
DropdownRules.PAD = 6 -- design px inside the list's edge
DropdownRules.OFFSET = 4 -- design px between the button and the list
DropdownRules.LIST_WIDTH = 300 -- design px: the least the open list takes, so a long name reads

-- How many whole options the list shows: all of them up to MAX_ROWS, fewer when `space` (design px beside the button)
-- holds fewer, never under one. The list never covers its own button.
function DropdownRules.rowsShown(count: number, space: number?): number
	local most = math.min(count, DropdownRules.MAX_ROWS)
	if space then
		local step = DropdownRules.ROW + DropdownRules.GAP
		most =
			math.min(most, math.floor((space - 2 * DropdownRules.PAD + DropdownRules.GAP) / step))
	end
	return math.max(1, most)
end

function DropdownRules.listHeight(count: number, space: number?): number
	-- whole options only: the list scrolls a whole option at a time (DropdownRules.scrollTo), so no option is ever cut
	-- in half at its edge, and its scroll bar says there is more
	local shown = DropdownRules.rowsShown(count, space)
	return shown * DropdownRules.ROW + (shown - 1) * DropdownRules.GAP + 2 * DropdownRules.PAD
end

-- How far down (design px) a list of `count` options showing `shown` at once scrolls so option `index` shows, a whole
-- option at a time: 0 while it is among the first shown, else just enough to bring it to the bottom.
function DropdownRules.scrollTo(count: number, index: number, shown: number?): number
	local rowsShown = shown or DropdownRules.rowsShown(count)
	local most = math.max(0, count - rowsShown)
	local rows = math.clamp(index - rowsShown, 0, most)
	return rows * (DropdownRules.ROW + DropdownRules.GAP)
end

function DropdownRules.place(
	top: number,
	height: number,
	listH: number,
	room: number
): (number, boolean)
	local below = room - (top + height + DropdownRules.OFFSET)
	local above = top - DropdownRules.OFFSET
	local up = listH > below and (listH <= above or above > below)
	local y = if up then top - DropdownRules.OFFSET - listH else top + height + DropdownRules.OFFSET
	return math.clamp(y, 0, math.max(0, room - listH)), up
end

function DropdownRules.picked(options: { Option }, id: string?): Option?
	for _, option in options do
		if option.id == id then
			return option
		end
	end
	return options[1]
end

return table.freeze(DropdownRules)
