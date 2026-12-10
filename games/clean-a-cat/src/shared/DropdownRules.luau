--!strict
-- DropdownRules: the pure rules behind UI/Dropdown (issue 2716, switch settingsDropdowns), the shared pick-one menu:
-- one button that shows the picked option in words with a small picture, and a tap opens the list of options.
--
--   DropdownRules.MAX_ROWS                     options the list shows before it scrolls
--   DropdownRules.ROW                          design px: one option, 44 real px at the smallest scale (0.75)
--   DropdownRules.GAP                          design px between two options
--   DropdownRules.LIST_WIDTH                   design px: the least width of the open list
--   DropdownRules.listHeight(count)            the open list's height in design px (scrolls past MAX_ROWS)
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

function DropdownRules.listHeight(count: number): number
	local shown = math.clamp(count, 1, DropdownRules.MAX_ROWS)
	-- past MAX_ROWS half of the next option peeks out, so it reads as a list that scrolls
	local peek = if count > DropdownRules.MAX_ROWS then DropdownRules.ROW / 2 else 0
	return shown * DropdownRules.ROW
		+ (shown - 1) * DropdownRules.GAP
		+ 2 * DropdownRules.PAD
		+ peek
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
