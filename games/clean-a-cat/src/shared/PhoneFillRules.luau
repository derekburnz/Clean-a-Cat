--!strict
-- PhoneFillRules (switch phoneFill, issue 3239). The all menus pass (issue 3223) measured every window on phones:
-- most take 93 to 95% of the free width, but eleven sat small in the middle (the Crate shelf with one crate 26 to
-- 31%, the Town map 32 to 43%, Plus 41 to 50%, Rename 44 to 55%, Feedback 47 to 60% and more). Derek's rule
-- (2026-12-09): menus use more of the phone screen. With the switch on, on a phone (a touch screen that is short,
-- Kit.screenScale) each window listed here:
--   * asks for a wider card (`wide` design px, or the whole room with `room`), its pieces laid out in it by its own
--     module, and
--   * with `grow`, is scaled up as one piece (words, buttons, pictures alike) as far as the room's width and height
--     allow (`grow` below), never over GROW_MAX. A window in a tab group does not grow: its tabs share one scale.
-- `least` is the share of the free width its card takes at least on a phone, which the UI gate scene PhoneFill
-- checks. Tablets, desktops and consoles are never touched. Needs windowFit (`on`). Pure, so tests/specs/PhoneFillRules.spec.luau covers it;
-- UI/Window reads it.
local PhoneFillRules = {}

PhoneFillRules.FLAG = "phoneFill"
-- It stands on windowFit: with that switch the coin pill steps away while a window is open, so a wider window's X
-- never stands on the coins.
PhoneFillRules.FIT_FLAG = "windowFit"

export type Rule = { least: number, wide: number?, room: boolean?, grow: boolean }

local WINDOWS: { [string]: Rule } = {
	CrateShelf = { least = 0.6, grow = true }, -- one crate's card: UI/CrateShelf widens the cards
	TownMap = { least = 0.6, grow = true }, -- UI/TownMapCard adds the places beside the map
	Plus = { least = 0.6, wide = 700, grow = true },
	Rename = { least = 0.6, wide = 640, grow = true },
	Feedback = { least = 0.7, wide = 820, grow = true }, -- its four choices in one row
	HelperLook = { least = 0.8, grow = true },
	Queue = { least = 0.65, grow = true }, -- three cats waiting; a longer line is wider
	PlayGifts = { least = 0.9, room = true, grow = false }, -- a tab group with Gift
	Gift = { least = 0.9, room = true, grow = false },
	SnowGlobe = { least = 0.9, room = true, grow = false }, -- its list already grows into the room (windowBig)
	Stall = { least = 0.9, room = true, grow = false }, -- the Market (marketRoom, issue 3887): wide cards, two across
	Starter = { least = 0.9, room = true, grow = true },
}
PhoneFillRules.WINDOWS = table.freeze(WINDOWS)

PhoneFillRules.GROW_MAX = 1.4 -- the most a window grows over the screen's own scale
PhoneFillRules.SIDE = 24 -- real px kept clear at each side of a grown card (what a whole width window keeps)
PhoneFillRules.EDGE = 8 -- real px kept clear above the X and below a grown card

function PhoneFillRules.on(isOn: (name: string) -> boolean): boolean
	return isOn(PhoneFillRules.FLAG) and isOn(PhoneFillRules.FIT_FLAG)
end

-- The rule for the window `name`, or nil: only with the switch `on`, on a `touch` screen that is `short` (a phone).
function PhoneFillRules.rule(name: string, on: boolean, touch: boolean, short: boolean): Rule?
	if not (on and touch and short) then
		return nil
	end
	return PhoneFillRules.WINDOWS[name]
end

-- The design width the window asks for: `own` (what it asks anywhere), or wider on a phone, never wider than `room`
-- (the room's width in design px) unless it already was.
function PhoneFillRules.width(rule: Rule, own: number, room: number): number
	if room <= 0 then
		return own
	end
	if rule.room then
		return math.max(own, math.floor(room))
	end
	local wide = rule.wide
	if wide then
		return math.max(own, math.min(wide, math.floor(room)))
	end
	return own
end

-- How many times larger a card `cardW` by `cardH` (with its X above it) is drawn in a room `roomW` by `roomH`, all
-- in real px at the screen's own scale: as large as both ways allow with SIDE and EDGE kept clear, 1 at least,
-- GROW_MAX at most. 1 for a rule that does not grow.
function PhoneFillRules.grow(
	rule: Rule,
	cardW: number,
	cardH: number,
	roomW: number,
	roomH: number
): number
	if not rule.grow or cardW <= 0 or cardH <= 0 then
		return 1
	end
	local across = (roomW - 2 * PhoneFillRules.SIDE) / cardW
	local down = (roomH - 2 * PhoneFillRules.EDGE) / cardH
	return math.clamp(math.min(across, down), 1, PhoneFillRules.GROW_MAX)
end

-- (the UI gate) The share of `roomW` a card `cardW` wide takes.
function PhoneFillRules.share(cardW: number, roomW: number): number
	return if roomW > 0 then cardW / roomW else 0
end

return PhoneFillRules
