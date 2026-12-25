--!strict
-- IndexListRules: the tabbed Index as one scrolling list (issue 2709, switch indexOneList, off by default). Derek,
-- 2026-12-09: the rarity chips under the Cats, Pets and Cosmetics tabs felt cramped, so with the switch on a tab shows
-- every rarity one under another: a header in the rarity's colour (its name, count and bar) divides the list, then
-- that rarity's cards. The blocks keep the order the chips had, so a running event's own block comes first.
-- Pure: it reads the pages IndexTabRules makes and decides nothing about stamps or chances.
local IndexTabRules = require(script.Parent:WaitForChild("IndexTabRules"))

local IndexListRules = {}

IndexListRules.FLAG = "indexOneList"

export type Block = {
	key: string, -- the chip it replaces: a rarity, a cosmetic kind or IndexTabRules.EVENT
	title: string, -- the header's words
	event: boolean, -- drawn in the event's colour
	have: number,
	total: number,
	sections: { IndexTabRules.Section },
	bands: boolean, -- the block holds more than one section, so each keeps its own small band under the header
}

-- One block per chip, in the chip order, each with the sections `sectionsOf(key)` gives for it (the page the chip
-- showed). A block with no cards is left out. A block with one section takes that section's title for its header.
function IndexListRules.blocks(
	chips: { IndexTabRules.Chip },
	sectionsOf: (key: string) -> { IndexTabRules.Section }
): { Block }
	local out: { Block } = {}
	for _, chip in chips do
		local sections = sectionsOf(chip.key)
		local cards = 0
		for _, section in sections do
			cards += #section.items
		end
		if cards == 0 then
			continue
		end
		local event = chip.key == IndexTabRules.EVENT
		local only = if #sections == 1 then sections[1] else nil
		local title = if only then only.title else chip.key
		table.insert(out, {
			key = chip.key,
			title = if event then `{title} • Event` else title,
			event = event,
			have = chip.have,
			total = chip.total,
			sections = sections,
			bands = #sections > 1,
		})
	end
	return out
end

-- The card `id` in `blocks`, or the first card when it is not there (nil when there are no cards), and its block's key.
function IndexListRules.itemOf(blocks: { Block }, id: string?): (IndexTabRules.Item?, string?)
	for _, block in blocks do
		for _, section in block.sections do
			for _, item in section.items do
				if item.id == id then
					return item, block.key
				end
			end
		end
	end
	for _, block in blocks do
		for _, section in block.sections do
			local first = section.items[1]
			if first then
				return first, block.key
			end
		end
	end
	return nil, nil
end

-- (menuTidy, issue 4372) the one-word names too wide for a phone's card, each in two halves; a name with a space parts
-- at the space.
local HALVES = table.freeze({
	Blueberry = "Blue-\nberry",
	Bubblegum = "Bubble-\ngum",
	Butterscotch = "Butter-\nscotch",
	Candyfloss = "Candy-\nfloss",
	Clockwork = "Clock-\nwork",
	Honeycomb = "Honey-\ncomb",
	Jellybean = "Jelly-\nbean",
	Lemondrop = "Lemon-\ndrop",
	Marmalade = "Marma-\nlade",
	Marshmallow = "Marsh-\nmallow",
	Peppermint = "Pepper-\nmint",
	Snowdrop = "Snow-\ndrop",
	Toadstool = "Toad-\nstool",
})

-- `name` over two rows for a card too narrow for it, or nil when it has nowhere to part.
function IndexListRules.twoRows(name: string): string?
	local first, rest = string.match(name, "^(%S+) (.+)$")
	if first and rest then
		return `{first}\n{rest}`
	end
	return (HALVES :: { [string]: string })[name]
end

return table.freeze(IndexListRules)
