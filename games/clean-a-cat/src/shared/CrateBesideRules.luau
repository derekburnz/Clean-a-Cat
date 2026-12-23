--!strict
-- CrateBesideRules (issue 4052, switch crateBeside; seen at 705 x 338 while fixing the 2026-12-22 bug run's finding 4):
-- on a short phone the Pets window stacked the Fuse all heading and the crates row over the pets list, which left the
-- list about a picture tall. A tile was cut at the window's foot and its Fuse pill needed a scroll. With the switch
-- on, on a short screen with both showing, the crates card stands in the heading row beside Fuse all and says its
-- count as "x9", so the list gets the crates row's height. Pure, so tests/specs/CrateBesideRules.spec.luau covers it;
-- UI/PetsWindow places the pieces.
local CrateBesideRules = {}

CrateBesideRules.FLAG = "crateBeside"

-- Design px.
CrateBesideRules.GAP = 10 -- between Fuse all and the card: the heading row's own gap
CrateBesideRules.INSET = 3 -- the card's buttons from its top and its bottom
CrateBesideRules.EDGE = 6 -- the card's button from its right edge
CrateBesideRules.BETWEEN = 8 -- between the "i" and the button
CrateBesideRules.LEFT = 56 -- where the count starts: after the crate's picture and its red "!"
CrateBesideRules.AFTER = 6 -- between the count and the next piece

-- The count beside the crate's picture: "x9". The picture says what is counted.
function CrateBesideRules.count(crates: number): string
	return `x{math.max(math.floor(crates), 0)}`
end

-- Whether the card stands beside Fuse all: the switch, a short screen, Fuse all showing and a crate held.
function CrateBesideRules.wanted(
	on: boolean,
	short: boolean,
	fuseAll: boolean,
	crates: number
): boolean
	return on and short and fuseAll and crates > 0
end

export type Row = {
	card: number, -- the card's width
	high: number, -- the card's height, which the heading row takes
	button: number, -- the width of Open (or Look inside)
	info: number, -- the side of the round "i", 0 without it
	line: number, -- the room the count has
}

-- The card's pieces in a heading row `leftW` wide beside a Fuse all `fuseW` wide, or nil when the count has no room
-- (the rows then stay stacked). `tap` is the 44 real px tap in design px, the height of every button here; `buttonW`
-- what the button's word needs; `quick` whether the "i" shows; `countW` the count's own width; `side` the room the
-- card keeps clear at the column's right edge for its outline.
function CrateBesideRules.row(
	leftW: number,
	fuseW: number,
	tap: number,
	buttonW: number,
	quick: boolean,
	countW: number,
	side: number
): Row?
	local card = math.floor(leftW - fuseW - CrateBesideRules.GAP - side)
	local button = math.max(math.ceil(buttonW), tap)
	local info = if quick then tap else 0
	local line = card
		- CrateBesideRules.LEFT
		- CrateBesideRules.AFTER
		- (if quick then info + CrateBesideRules.BETWEEN else 0)
		- button
		- CrateBesideRules.EDGE
	if line < countW then
		return nil
	end
	return {
		card = card,
		high = tap + 2 * CrateBesideRules.INSET,
		button = button,
		info = info,
		line = line,
	}
end

return CrateBesideRules
