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
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local CosmeticCrateRules = require(script.Parent:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local CrateViewRules = require(script.Parent:WaitForChild("CrateViewRules"))
local FirstWallRules = require(script.Parent:WaitForChild("FirstWallRules"))
local IndexRules = require(script.Parent:WaitForChild("IndexRules"))
local IndexViewRules = require(script.Parent:WaitForChild("IndexViewRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local TrueWordsRules = require(script.Parent:WaitForChild("TrueWordsRules"))

local IndexTabRules = {}

IndexTabRules.FLAG = "indexTabs"
IndexTabRules.CATS = "Cats"
IndexTabRules.PETS = "Pets"
IndexTabRules.COSMETICS = "Cosmetics"
IndexTabRules.EVENT = "Event" -- the chip of a running event's own items, first on its tab
IndexTabRules.TABS =
	table.freeze({ IndexTabRules.CATS, IndexTabRules.PETS, IndexTabRules.COSMETICS }) :: { string }
-- The Cosmetics tab's chips: one per kind of look (PassWearRules.KINDS), in this order.
-- (petAccessories, issue 2995) the face and back kinds share one chip, Accessories, after Outfits.
IndexTabRules.COSMETIC_CHIPS = table.freeze({
	outfit = "Outfits",
	theme = "Spa looks",
	face = "Accessories",
	back = "Accessories",
}) :: { [string]: string }
IndexTabRules.COSMETIC_SAY = table.freeze({
	outfit = "Pet outfit",
	theme = "Spa look",
	face = "Pet accessory",
	back = "Pet accessory",
}) :: { [string]: string }

-- Where the pets that come from no crate are found (CrateRules.GIFT_PETS).
IndexTabRules.PET_SOURCES = table.freeze({
	Starcoat = "The gift stand at your spa",
	Midas = "The Spa Starter Pack",
	Pompom = "The CatPass, season 1",
	Snooze = "The CatPass, season 2",
	Jingle = "The Winter Bells shop at the Event Booth",
}) :: { [string]: string }

export type Item = {
	id: string,
	name: string, -- what the card says once found; a "?" card shows "???"
	rarity: string,
	found: boolean,
	isNew: boolean,
	washed: boolean?, -- cats only: the Washed and Resident stamps
	resident: boolean?,
	chance: string?, -- pets and cosmetics: the chance line and where to get it, worked out with the page
	where: string?,
	status: string?, -- cosmetics: the panel's status line
	icon: string?, -- cosmetics: the Icons name of the picture once found
}

-- One look the game has, for the Cosmetics tab (built from PassWearRules.ITEMS and ChristmasRules.ITEMS).
export type Cosmetic = {
	id: string,
	kind: string, -- a PassWearRules kind: "outfit", "theme", "face" or "back"
	name: string,
	icon: string,
	where: string,
	event: boolean, -- sold only during its event: in the Event chip while it runs, else shown only once owned
	-- (indexNoEvent: false for a look the Cosmetic Crate gives, so it is always listed, with its kind)
	chance: string?, -- an event roll's chance line ("Snow globe 12.5%"); nil: never random
}

-- One crate in play and its chance list (CrateRules.odds), for the Pets tab.
export type CrateOdds = {
	name: string, -- "Bubble Crate"
	odds: { CrateRules.Odds },
}

-- A running event's own items, for its chip: { title = "Winter Bells", ids = { "Jingle" } }.
export type EventList = {
	title: string,
	ids: { string },
	chances: { [string]: string }?, -- an event roll's chance line per id ("Snow globe 2.5%"), shown with the item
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

-- Pets that only an event gives (they leave the list once their event ends, unless owned).
local EVENT_PETS = table.freeze({ Jingle = true }) :: { [string]: boolean }
function IndexTabRules.isEventPet(pet: string): boolean
	return EVENT_PETS[pet] == true
end

-- (switch indexOdds, issue 4464) Lucky Day's chances on the Cats tab, and while a winter event runs the Snow Crate's
-- pets on the event's chip with their chances, where they read "Not from crates".
IndexTabRules.ODDS_FLAG = "indexOdds"

-- (switch indexNoEvent, issue 4745; Derek 2026-12-27: "old mentions of event cosmetics/cats just add them to normal
-- index area") No event chip, colour or word: the old event pets stand in their rarity's list and the old event looks
-- with their kind, found or not, each with the crate that gives it now and its chance. Needs cosmeticCrates, the switch
-- that puts them in those crates.
IndexTabRules.NO_EVENT_FLAG = "indexNoEvent"
IndexTabRules.LOOK_WHERE = "Cosmetic Crates, from quests and gifts"

function IndexTabRules.noEvent(isOn: ((flag: string) -> boolean)?): boolean
	return (isOn or LiveFlags.isOn)(IndexTabRules.NO_EVENT_FLAG) and CosmeticCrateRules.on(isOn)
end

-- (indexNoEvent) `look` as the Cosmetic Crate gives it: its picture, and its chance for a player whose crate looks are
-- `crateOwned` (CosmeticCrateRules.OWNED_ATTRIBUTE), from the crate's own chance list. A look the crate does not hold
-- comes back as it is.
function IndexTabRules.crateLook(look: Cosmetic, crateOwned: { string }): Cosmetic
	if CosmeticCrateRules.lookOf(look.id) == nil then
		return look
	end
	local out = table.clone(look)
	out.event = false
	out.icon = CosmeticCrateRules.face(look.id).icon
	out.where = IndexTabRules.LOOK_WHERE
	out.chance = if FirstWallRules.marked(crateOwned)
		then "After your first wallpaper" -- (firstWalls) the next crate holds only those
		else "You have it: no crate gives it twice"
	for _, row in CosmeticCrateRules.odds(crateOwned) do
		if row.prize == look.id then
			out.chance = `{CosmeticCrateRules.NAME} {CosmeticCrateRules.percentText(row.percent)}`
		end
	end
	return out
end

-- `ids`, an event's pets, with the pets of `crates` (the event's own crates) after them, each once.
function IndexTabRules.withCrates(ids: { string }, crates: { CrateOdds }): { string }
	local out = table.clone(ids)
	for _, crate in crates do
		for _, line in crate.odds do
			if line.percent > 0 and not table.find(out, line.pet) then
				table.insert(out, line.pet)
			end
		end
	end
	return out
end

-- The Pets tab: every pet a crate in play can give or a gift source has, by rarity (CrateRules.rarityOf through
-- `rarityOf`), plus any pet the player owns that neither lists. While an event runs (`event`) its pets have their own
-- Event chip, first and picked by default; once it ends an event pet shows only if owned. `owned` holds the kinds the
-- player has (the pets list), so a pet once found stays found: pets are never sold or lost (fusing keeps the kind).
-- `noEvent` (IndexTabRules.noEvent): an old event pet comes from its crate alone, no event shop is named.
function IndexTabRules.petPage(
	owned: { [string]: boolean },
	chip: string?,
	crates: { CrateOdds },
	rarityOf: (pet: string) -> string?,
	event: EventList?,
	now: number?, -- which CatPass season runs (CatPassRules.listed); nil: now
	noEvent: boolean?
): Page
	local order: { string } = {}
	local seen: { [string]: boolean } = {}
	local chances: { [string]: { string } } = {}
	local function add(pet: string)
		if not seen[pet] then
			seen[pet] = true
			table.insert(order, pet)
		end
	end
	for _, crate in crates do
		for _, line in crate.odds do
			if line.percent > 0 then
				add(line.pet)
				local list = chances[line.pet] or {}
				table.insert(list, `{crate.name} {CrateViewRules.percentText(line.percent)}`)
				chances[line.pet] = list
			end
		end
	end
	local inEvent: { [string]: boolean } = {}
	if event then
		for _, pet in event.ids do
			inEvent[pet] = true
		end
	end
	local gifts: { string } = {}
	for pet in IndexTabRules.PET_SOURCES do
		table.insert(gifts, pet)
	end
	table.sort(gifts)
	for _, pet in gifts do
		-- an event's pet only while its event runs, and a CatPass season's only while that season runs, or once owned
		if
			owned[pet]
			or inEvent[pet]
			or (not IndexTabRules.isEventPet(pet) and CatPassRules.listed(pet, now))
		then
			add(pet)
		end
	end
	local extra: { string } = {}
	for pet in owned do
		if not seen[pet] and rarityOf(pet) ~= nil then
			table.insert(extra, pet)
		end
	end
	table.sort(extra)
	for _, pet in extra do
		add(pet)
	end

	local function item(pet: string, rarity: string): Item
		local found = owned[pet] == true
		local lines = chances[pet]
		local from: string? = if noEvent and IndexTabRules.isEventPet(pet)
			then nil
			else IndexTabRules.PET_SOURCES[pet]
		local source: string? = if from then TrueWordsRules.now(from) else nil -- (trueWords)
		local rolled: string? = if event and event.chances then event.chances[pet] else nil
		return {
			id = pet,
			name = if found then pet else "???",
			rarity = rarity,
			found = found,
			isNew = false,
			chance = if lines and rolled
				then `{table.concat(lines, ", ")}, {rolled}`
				elseif lines then table.concat(lines, ", ")
				elseif rolled then rolled
				else "Not from crates",
			where = if source and lines
				then `{source}, or a crate`
				elseif source then source
				elseif lines then "A crate: open one from your crates"
				else "Found earlier",
		}
	end

	local chips: { Chip } = {}
	local sections: { Section } = {}
	local have, total = 0, 0
	local keys: { string } = {}
	local lists: { [string]: { string } } = {}
	if event and #event.ids > 0 then
		table.insert(keys, IndexTabRules.EVENT)
		lists[IndexTabRules.EVENT] = event.ids
	end
	for _, rarity in CatRules.RARITIES do
		local pets: { string } = {}
		for _, pet in order do
			if rarityOf(pet) == rarity and not inEvent[pet] then
				table.insert(pets, pet)
			end
		end
		if #pets > 0 then
			table.insert(keys, rarity)
			lists[rarity] = pets
		end
	end
	local picked = keys[1] or "Common"
	for _, key in keys do
		local found = 0
		for _, pet in lists[key] do
			if owned[pet] then
				found += 1
			end
		end
		table.insert(chips, { key = key, have = found, total = #lists[key] })
		have += found
		total += #lists[key]
		if key == chip then
			picked = key
		end
	end
	local items: { Item } = {}
	local chosen: { string } = lists[picked] or {}
	for _, pet in chosen do
		table.insert(items, item(pet, rarityOf(pet) or "Common"))
	end
	local isEvent = picked == IndexTabRules.EVENT
	table.insert(sections, {
		title = if isEvent and event then event.title else `{picked} pets`,
		event = isEvent,
		items = items,
	})
	return {
		tab = IndexTabRules.PETS,
		have = have,
		total = total,
		chip = picked,
		chips = chips,
		sections = sections,
	}
end

-- The Cosmetics tab: the pets' outfits and the spa looks (owned by "<kind>:<id>", as the CatPass keeps them). A look is
-- never random, so its chance line says so. A running event's looks have their own Event chip, first and picked; after
-- the event they show only once owned.
function IndexTabRules.cosmeticPage(
	owned: { [string]: boolean },
	chip: string?,
	looks: { Cosmetic },
	eventTitle: string?
): Page
	local keys: { string } = {}
	local lists: { [string]: { Cosmetic } } = {}
	local function put(key: string, look: Cosmetic)
		local list = lists[key]
		if list == nil then
			list = {}
			lists[key] = list
		end
		table.insert(list, look)
	end
	for _, look in looks do
		local mine = owned[`{look.kind}:{look.id}`] == true
		if look.event and eventTitle ~= nil then
			put(IndexTabRules.EVENT, look)
		elseif not look.event or mine then
			put(IndexTabRules.COSMETIC_CHIPS[look.kind] or look.kind, look)
		end
	end
	if lists[IndexTabRules.EVENT] then
		table.insert(keys, IndexTabRules.EVENT)
	end
	for _, kind in { "outfit", "face", "theme" } do
		local key = IndexTabRules.COSMETIC_CHIPS[kind]
		if lists[key] then
			table.insert(keys, key)
		end
	end
	local chips: { Chip } = {}
	local have, total = 0, 0
	local picked = keys[1] or IndexTabRules.COSMETIC_CHIPS.outfit
	for _, key in keys do
		local found = 0
		for _, look in lists[key] do
			if owned[`{look.kind}:{look.id}`] then
				found += 1
			end
		end
		table.insert(chips, { key = key, have = found, total = #lists[key] })
		have += found
		total += #lists[key]
		if key == chip then
			picked = key
		end
	end
	local items: { Item } = {}
	local chosenLooks: { Cosmetic } = lists[picked] or {}
	for _, look in chosenLooks do
		local found = owned[`{look.kind}:{look.id}`] == true
		local say = IndexTabRules.COSMETIC_SAY[look.kind] or look.kind
		table.insert(items, {
			id = `{look.kind}:{look.id}`,
			name = if found then look.name else "???",
			rarity = picked,
			found = found,
			isNew = false,
			chance = look.chance or "Not random: you choose it",
			where = look.where,
			status = `{say} • {if found then "owned" else "not found yet"}`,
			icon = look.icon,
		})
	end
	local isEvent = picked == IndexTabRules.EVENT
	return {
		tab = IndexTabRules.COSMETICS,
		have = have,
		total = total,
		chip = picked,
		chips = chips,
		sections = {
			{
				title = if isEvent and eventTitle then eventTitle else picked,
				event = isEvent,
				items = items,
			},
		},
	}
end

-- The side panel for a pet or a cosmetic: the chance and where lines its page worked out.
function IndexTabRules.itemDetail(item: Item, kind: string): Detail
	return {
		title = item.name,
		status = item.status
			or `{item.rarity} {kind} • {if item.found then "found" else "not found yet"}`,
		chance = item.chance or "",
		where = item.where or "",
	}
end

-- The side panel for a cat: its chance at the player's star tier and Spa Sign share, found or not, and where it comes from.
-- `rush` (switch indexOdds, issue 4464): Lucky Day's or a rare rush's, as the door rolls now; nil for none.
function IndexTabRules.catDetail(item: Item, tier: number?, rarer: number?, rush: number?): Detail
	local special = item.rarity == CatRules.SPECIAL
	return {
		title = item.name,
		status = `{item.rarity} cat • {if item.found then "washed" else "not found yet"}`,
		chance = IndexViewRules.chanceLine(item.rarity, tier, rarer, rush),
		where = if special
			then "A special visitor brings it now and then"
			else `{item.rarity} customers at your door`,
	}
end

return table.freeze(IndexTabRules)
