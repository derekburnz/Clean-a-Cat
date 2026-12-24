--!strict
-- ShelfPageRules: the Crates window's side arrows and the yellow arrow that leads to the crate to open (switch
-- shelfPages, issue 4290; Derek 2026-12-24: "gift crate goal is hard to see because its on the right maybe make side
-- arrows like the battlepass to click along it with a yellow arrow pointing there inside the menu for this step").
-- A row of cards too wide for the window shows whole cards only, as many as fit between two round arrows, and an arrow
-- moves it on by that many. On a goal to open a crate with a crate held, the yellow arrow is on the side arrow toward
-- the held crate while its card is out of view, then on that card's Open. Client only. Pure, so
-- tests/specs/ShelfPageRules.spec.luau covers it; UI/SidePager draws the arrows, UI/CrateShelf the row.
local CrateGoalRules = require(script.Parent:WaitForChild("CrateGoalRules"))

local ShelfPageRules = {}

ShelfPageRules.FLAG = "shelfPages"
ShelfPageRules.FIRST_STEP = "crate1" -- "Open a crate", the other list's crate goal (GuideRules)
ShelfPageRules.WIDER = 1.15 -- a card grows at most this much to fill the row (a phone's cards fill it all)

export type Row = {
	page: number, -- whole cards in view at once
	cardW: number,
	view: number, -- the row's own width between the arrows
}

-- The row for `count` cards that do not all fit. `room`: the design px between the arrows; `side`: kept clear at each
-- end of the row; `minCard` and `cardW`: the narrowest a card gets, and its usual width.
function ShelfPageRules.row(
	count: number,
	room: number,
	side: number,
	gap: number,
	minCard: number,
	cardW: number,
	fill: boolean
): Row
	local inside = room - 2 * side
	local page = math.clamp(math.floor((inside + gap) / (minCard + gap)), 1, math.max(1, count - 1))
	local wide = math.floor((inside - (page - 1) * gap) / page)
	if not fill then
		wide = math.min(wide, math.floor(cardW * ShelfPageRules.WIDER))
	end
	return { page = page, cardW = wide, view = page * wide + (page - 1) * gap + 2 * side }
end

-- The card at the row's left end after a tap on an arrow (`way` -1 or 1) with card `first` there now.
function ShelfPageRules.after(first: number, way: number, page: number, count: number): number
	return math.clamp(first + way * page, 1, math.max(1, count - page + 1))
end

-- Whether the yellow arrow leads through the crate windows now: the switch on, a goal to open a crate not done yet and
-- a pet crate held. `get(name)` reads a Player attribute.
function ShelfPageRules.leads(
	id: string?,
	ready: unknown,
	get: (name: string) -> unknown,
	isOn: (flag: string) -> boolean
): boolean
	return (id == CrateGoalRules.STEP or id == ShelfPageRules.FIRST_STEP)
		and isOn(ShelfPageRules.FLAG)
		and ready ~= true
		and CrateGoalRules.holds(get)
end

return table.freeze(ShelfPageRules)
