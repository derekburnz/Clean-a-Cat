--!strict
-- IndexTabRules: what the tabbed Index shows (issue 2189, Derek 2026-12-08: "the main tab will be cats from customers,
-- but then there should also be pets, and then there will also be cosmetics for index"). Behind the switch indexTabs,
-- off by default; with it on the HUD's Index button opens UI/IndexTabs instead of the old Cat Index window.
--
-- Each tab is a list of items in rarity chips. A page is one tab with one chip picked: the tab's count (12/106), each
-- chip's count and bar, and the picked chip's sections (an event's own section first while its event runs). An item
-- not found yet is a "?" card with no name, but its rarity and its chance stay shown (rule 9: odds always shown).
-- Pure, so tests/specs/IndexTabRules.spec.luau covers it. It reads the stamps IndexService sends (IndexRules entries)
-- and the chance board's own numbers (IndexViewRules.chanceLine); it never decides a stamp.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local IndexRules = require(script.Parent:WaitForChild("IndexRules"))
local IndexViewRules = require(script.Parent:WaitForChild("IndexViewRules"))

local IndexTabRules = {}

IndexTabRules.FLAG = "indexTabs"
IndexTabRules.CATS = "Cats"
-- The tabs in their order. Pets and Cosmetics join with their own PRs (issue 2189 is split one PR per tab).
IndexTabRules.TABS = table.freeze({ IndexTabRules.CATS }) :: { string }

export type Item = {
	id: string,
	name: string, -- what the card says once found; a "?" card shows "???"
	rarity: string,
	found: boolean,
	isNew: boolean,
	washed: boolean?, -- cats only: the Washed and Resident stamps
	resident: boolean?,
}

export type Chip = {
	key: string, -- a rarity
	have: number,
	total: number,
}

export type Section = {
	title: string,
	event: boolean, -- an event's own section: drawn in the event's colour, first on the page
	items: { Item },
}

export type Page = {
	tab: string,
	have: number,
	total: number,
	chip: string, -- the chip shown (the one asked for, or the first when that one is not on this tab)
	chips: { Chip },
	sections: { Section },
}

export type Detail = {
	title: string, -- the name, or "???" while not found
	status: string, -- "Rare cat" and whether it is found
	chance: string, -- the chance line: always shown, found or not
	where: string, -- where to get it
}

-- "12/106"
function IndexTabRules.countText(have: number, total: number): string
	return `{have}/{total}`
end

-- A bar's fill, 0 to 1.
function IndexTabRules.share(have: number, total: number): number
	if total <= 0 then
		return 0
	end
	return math.clamp(have / total, 0, 1)
end

local function catItem(
	cat: string,
	rarity: string,
	entries: { [string]: IndexRules.Entry },
	newCats: { [string]: boolean }?
): Item
	local entry = entries[cat]
	local washed = entry ~= nil and entry.washed
	return {
		id = cat,
		name = if washed then cat else "???",
		rarity = rarity,
		found = washed,
		isNew = washed and newCats ~= nil and newCats[cat] == true,
		washed = washed,
		resident = entry ~= nil and entry.resident,
	}
end

-- The Cats tab: the customers' cats by rarity, then the special visitors' cats in a Special chip while `specialOn`.
-- `roster` is CatRules.roster() and `specials` CatRules.specialCats(); both are passed so a test can pick them.
function IndexTabRules.catPage(
	entries: { [string]: IndexRules.Entry },
	chip: string?,
	newCats: { [string]: boolean }?,
	roster: { [string]: { string } },
	specials: { string },
	specialOn: boolean
): Page
	local lists: { { key: string, cats: { string } } } = {}
	for _, rarity in CatRules.RARITIES do
		local cats: { string } = roster[rarity] or {}
		table.insert(lists, { key = rarity, cats = cats })
	end
	if specialOn then
		table.insert(lists, { key = CatRules.SPECIAL, cats = specials })
	end
	local chips: { Chip } = {}
	local have, total = 0, 0
	local picked = lists[1].key
	for _, list in lists do
		local washed = IndexRules.washedCount(entries, list.cats)
		table.insert(chips, { key = list.key, have = washed, total = #list.cats })
		have += washed
		total += #list.cats
		if list.key == chip then
			picked = list.key
		end
	end
	local items: { Item } = {}
	for _, list in lists do
		if list.key == picked then
			for _, cat in list.cats do
				table.insert(items, catItem(cat, list.key, entries, newCats))
			end
		end
	end
	local title = if picked == CatRules.SPECIAL then "Special visitors' cats" else `{picked} cats`
	return {
		tab = IndexTabRules.CATS,
		have = have,
		total = total,
		chip = picked,
		chips = chips,
		sections = { { title = title, event = false, items = items } },
	}
end

-- The side panel for a cat: its chance at the player's star tier and Spa Sign share, found or not, and where it comes from.
function IndexTabRules.catDetail(item: Item, tier: number?, rarer: number?): Detail
	local special = item.rarity == CatRules.SPECIAL
	return {
		title = item.name,
		status = `{item.rarity} cat • {if item.found then "washed" else "not found yet"}`,
		chance = IndexViewRules.chanceLine(item.rarity, tier, rarer),
		where = if special
			then "A special visitor brings it now and then"
			else `{item.rarity} customers at your door`,
	}
end

return table.freeze(IndexTabRules)
