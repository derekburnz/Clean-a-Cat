--!strict
-- QuestRoomRules (switch questRoom, issue 5340): where the Quests window goes on a phone. Beside Roblox's own buttons it
-- has the whole height of the screen; under them it has the whole width. Pure, so
-- tests/specs/QuestRoomRules.spec.luau covers it. All in real px of one space.
--
--   QuestRoomRules.pick(screen, least)   the box the window's card fills: beside the buttons when it is `least` wide or
--                                        more there, else under them
local QuestRoomRules = {}

QuestRoomRules.FLAG = "questRoom"
QuestRoomRules.GAP = 4 -- between the card and Roblox's buttons, the safe area's right side and the screen's top
QuestRoomRules.SIDE = 24 -- at each side of a card under the buttons, as every window keeps on a phone
QuestRoomRules.EDGE = 2 -- under Roblox's top bar and over the bottom

export type Screen = {
	left: number, -- the safe area's sides
	right: number,
	top: number, -- the screen's top
	bar: number, -- the bottom of Roblox's top bar
	bottom: number,
	freeLeft: number, -- the free part of the top bar, between Roblox's buttons at its two ends
	freeRight: number,
}
export type Room = { left: number, right: number, top: number, bottom: number, beside: boolean }

function QuestRoomRules.pick(screen: Screen, least: number): Room
	local bottom = screen.bottom - QuestRoomRules.EDGE
	local left = math.max(screen.left, screen.freeLeft) + QuestRoomRules.GAP
	-- the free part ends a little before the safe area does although nothing stands there; only a button there counts
	local right = screen.right
	if right - screen.freeRight > QuestRoomRules.SIDE then
		right = screen.freeRight
	end
	right -= QuestRoomRules.GAP
	if screen.freeLeft > screen.left and right - left >= least then
		return {
			left = left,
			right = right,
			top = screen.top + QuestRoomRules.GAP,
			bottom = bottom,
			beside = true,
		}
	end
	return {
		left = screen.left + QuestRoomRules.SIDE,
		right = screen.right - QuestRoomRules.SIDE,
		top = screen.bar + QuestRoomRules.EDGE,
		bottom = bottom,
		beside = false,
	}
end

return table.freeze(QuestRoomRules)
