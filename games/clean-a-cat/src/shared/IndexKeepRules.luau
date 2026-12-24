--!strict
-- IndexKeepRules (switch indexKeep, issue 4285): the tabbed Index keeps the pieces it drew and builds again only what
-- changed. These are the keys it compares: a piece's key holds everything the piece shows, so two equal keys draw the
-- same piece. A field a card starts to draw must be added to its key here. Pure, so the unit tests can run it.
--   IndexKeepRules.cardKey(item)                  one card
--   IndexKeepRules.headKey(block, reward, width)  a rarity's header, with its next reward's words
--   IndexKeepRules.shapeKey(block)                the block's bands and grids: when it differs the block is built whole
--   IndexKeepRules.cardIds(items)                 each card's own id in its grid (a second "Bow" is "Bow#2")
local IndexListRules = require(script.Parent:WaitForChild("IndexListRules"))
local IndexTabRules = require(script.Parent:WaitForChild("IndexTabRules"))

local IndexKeepRules = {}

IndexKeepRules.FLAG = "indexKeep"

local FIELD, ROW = "\31", "\30"

function IndexKeepRules.cardKey(item: IndexTabRules.Item): string
	return table.concat({
		item.id,
		item.name,
		item.rarity,
		tostring(item.found),
		tostring(item.isNew),
		tostring(item.icon),
	}, FIELD)
end

function IndexKeepRules.headKey(block: IndexListRules.Block, reward: string?, width: number): string
	return table.concat({
		block.key,
		block.title,
		tostring(block.event),
		tostring(block.have),
		tostring(block.total),
		reward or "",
		tostring(width),
	}, FIELD)
end

function IndexKeepRules.shapeKey(block: IndexListRules.Block): string
	local out = { tostring(block.bands) }
	for _, section in block.sections do
		table.insert(out, `{section.title}{FIELD}{section.event}`)
	end
	return table.concat(out, ROW)
end

function IndexKeepRules.cardIds(items: { IndexTabRules.Item }): { string }
	local seen: { [string]: number } = {}
	local out: { string } = {}
	for index, item in items do
		local count = (seen[item.id] or 0) + 1
		seen[item.id] = count
		out[index] = if count == 1 then item.id else `{item.id}#{count}`
	end
	return out
end

return table.freeze(IndexKeepRules)
