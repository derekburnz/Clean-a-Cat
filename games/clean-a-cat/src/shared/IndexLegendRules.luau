--!strict
-- IndexLegendRules: the Index's rarity legend and card popout (issue 3284, switch indexLegend, off by default; needs
-- indexTabs and indexOneList). Derek, 2026-12-16: "instead of the box on the right replace that with little legend
-- where you can click that section common/uncommon/rare and it jumps your left side index scrolling to that section
-- like a shortcut", and a tapped cat "has a pop out menu with details of that cat can be closed by click anywhere
-- outside of the pop out and/or an X". With the switch on the one list's side panel is gone: a column of small
-- buttons, one per rarity block in its colour, stands in its place and a tap jumps the list to that block; a card
-- tap opens a popout with what the side panel said (the chance line always, found or not).
-- Pure: it reads the blocks IndexListRules makes and decides nothing about stamps or chances.
local IndexListRules = require(script.Parent:WaitForChild("IndexListRules"))
local IndexMilestones = require(script.Parent:WaitForChild("IndexMilestones"))
local IndexTabRules = require(script.Parent:WaitForChild("IndexTabRules"))

local IndexLegendRules = {}

IndexLegendRules.FLAG = "indexLegend"
IndexLegendRules.EVENT_LABEL = "Event"
-- Switch indexClaimSeen (issue 3284, Derek 2026-12-16: "index button has red exclamation mark with nothing new or to
-- claim"). The button's "!" was right: a step of another rarity was reached (one Legendary cat is half of two), but
-- the Index showed only the goal of the rarity in view and the whole Index's, so its Claim could not be seen. With
-- the switch on a reached step always shows: the goal beside the tabs is the first rarity with a step to claim when
-- the one in view has none, and that rarity's legend button wears a red "!".
IndexLegendRules.CLAIM_FLAG = "indexClaimSeen"

export type Row = {
	key: string, -- the block it jumps to
	label: string, -- the button's word: the rarity or kind, "Event" for a running event's block
	event: boolean,
	have: number,
	total: number,
}

-- One legend button per block, in the list's order.
function IndexLegendRules.rows(blocks: { IndexListRules.Block }): { Row }
	local out: { Row } = {}
	for _, block in blocks do
		table.insert(out, {
			key = block.key,
			label = if block.event then IndexLegendRules.EVENT_LABEL else block.key,
			event = block.event,
			have = block.have,
			total = block.total,
		})
	end
	return out
end

-- How many columns the legend stands in, in a room `room` high: the fewest, up to `most`, in which `count` buttons
-- `rowH` high with `gap` between them fit, so every section shows without scrolling wherever the screen allows (a
-- phone shows three rows, a very short one two). Where even `most` columns do not fit, `most`: the legend scrolls.
function IndexLegendRules.columns(
	count: number,
	rowH: number,
	gap: number,
	room: number,
	most: number
): number
	local top = math.max(1, math.min(most, count)) -- never more columns than buttons
	for columns = 1, top do
		local rows = math.ceil(math.max(count, 1) / columns)
		if rows * rowH + (rows - 1) * gap <= room then
			return columns
		end
	end
	return top
end

-- The block in view: the last one whose header's top edge is at or above `at` (the list's top edge plus a little),
-- the first when none is. `tops` are the headers' top edges in the list's order.
function IndexLegendRules.inView(tops: { number }, at: number): number
	local found = 1
	for index, top in tops do
		if top <= at then
			found = index
		end
	end
	return found
end

-- Whether `group` has a step reached and not yet claimed (its banner shows Claim).
function IndexLegendRules.ready(rows: { IndexMilestones.Row }, group: string): boolean
	local banner = IndexMilestones.banner(rows, group)
	return banner ~= nil and banner.ready
end

-- The rarity whose goal shows beside the tabs: `shown` (the one in view) while it has a step to claim or no other
-- has, else the first of `keys` (the list's order) that has one.
function IndexLegendRules.claimGroup(
	rows: { IndexMilestones.Row },
	keys: { string },
	shown: string
): string
	if IndexLegendRules.ready(rows, shown) then
		return shown
	end
	for _, key in keys do
		if IndexLegendRules.ready(rows, key) then
			return key
		end
	end
	return shown
end

-- The popout's stamps line for a cat: "Washed", "Resident", both, or "" (pets and looks have none).
function IndexLegendRules.stamps(item: IndexTabRules.Item): string
	local stamps: { string } = {}
	if item.washed then
		table.insert(stamps, "Washed")
	end
	if item.resident then
		table.insert(stamps, "Resident")
	end
	return table.concat(stamps, " and ")
end

return table.freeze(IndexLegendRules)
