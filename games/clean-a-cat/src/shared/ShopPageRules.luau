--!strict
-- ShopPageRules (switch shopPage, issue 4752; Derek 2026-12-27: "the one menu shop that you scroll through with sections
-- is much better (remove the tabs from left for more space and then just put codes area all the way at bottom. Make the
-- ui much more in your face and vibrant images also to help sell it"): what the Shop's one page holds and in what order,
-- each card's colours and picture, and which sections a player has really seen. UI/ShopPage draws it.
--
-- The sections keep the tabs' ids, so whoever opened a tab lands on its section and shop_tab and shop_tap count by the
-- same names (ShopTrackRules). Crates are not on the page: they sell from the Pets window with their odds.
--   Featured  the Starter Pack while it is offered, else not there
--   CatPass   while a season runs
--   Boosts    2x, 3x and 4x Coins
--   Passes    Every Pass on top while it can be bought, then the other passes, then Thank You
--   Packs     the looks packs
--   Codes     always last
-- Switch shopCheapFirst (issue 5145; Derek 2026-12-29: "2x money and starter packs did well normally"): the coin boosts
-- and the passes come before the CatPass, and a phone's first view holds the Starter Pack and the whole 2x card.
-- Pure, so tests/specs/ShopPageRules.spec.luau covers it.
local LooksPackRules = require(script.Parent:WaitForChild("LooksPackRules"))
local StoreTabRules = require(script.Parent:WaitForChild("StoreTabRules"))

local ShopPageRules = {}

ShopPageRules.FLAG = "shopPage"
ShopPageRules.CHEAP_FLAG = "shopCheapFirst"
ShopPageRules.SEEN_AFTER = 1 -- seconds half a section stays on screen before it counts as seen

type IsOn = (flag: string) -> boolean
export type Section = { id: string, title: string, entries: { StoreTabRules.Entry } }

local TITLES: { [string]: string } = {
	Featured = "Special offer",
	CatPass = "CatPass",
	Boosts = "More coins",
	Passes = "Passes",
	Packs = "Looks",
	Codes = "Codes",
}
local ORDER = { "Featured", "CatPass", "Boosts", "Passes", "Packs", "Codes" }
local CHEAP_ORDER = { "Featured", "Boosts", "Passes", "CatPass", "Packs", "Codes" }

local function orderOf(isOn: IsOn): { string }
	return if isOn(ShopPageRules.CHEAP_FLAG) then CHEAP_ORDER else ORDER
end

-- Cards side by side in a section (a wide card has its row alone).
local ACROSS: { [string]: number } = { Boosts = 3, Passes = 2, Packs = 2 }
function ShopPageRules.across(id: string): number
	return ACROSS[id] or 1
end

function ShopPageRules.on(isOn: IsOn): boolean
	return isOn(ShopPageRules.FLAG) and isOn(StoreTabRules.FLAG) and isOn(StoreTabRules.LOOK_FLAG)
end

-- The page's sections, top to bottom, none of them empty but Codes (its box is drawn by UI/CodesPage).
function ShopPageRules.sections(given: StoreTabRules.Input, isOn: IsOn): { Section }
	local input = table.clone(given)
	input.boostsInPasses = false
	input.starterInPasses = false
	input.buyersFirst = true -- Thank You ends the Passes section
	input.tidyGrid = true -- an owned Every Pass is one of the owned cards
	local out: { Section } = {}
	for _, id in orderOf(isOn) do
		local entries: { StoreTabRules.Entry } = {}
		if id == StoreTabRules.FIRST then
			local starter = StoreTabRules.starterEntry(input)
			if starter then
				entries = { starter }
			end
		elseif id ~= LooksPackRules.TAB or isOn(LooksPackRules.FLAG) then
			entries = StoreTabRules.entries(id, input)
		end
		if #entries > 0 or (id == "Codes" and isOn(StoreTabRules.CODES_FLAG)) then
			local section: Section = { id = id :: string, title = TITLES[id], entries = entries }
			table.insert(out, section)
		end
	end
	return out
end

-- The section to land on for anything asked for: that one, else the first ("Featured" while the page is still empty).
function ShopPageRules.clean(raw: unknown, sections: { Section }): string
	for _, section in sections do
		if section.id == raw then
			return section.id
		end
	end
	return if sections[1] then sections[1].id else StoreTabRules.FIRST
end

-- The section that holds card `key`, or nil.
function ShopPageRules.sectionOf(key: string, sections: { Section }): string?
	for _, section in sections do
		for _, entry in section.entries do
			if entry.key == key then
				return section.id
			end
		end
	end
	return nil
end

-- The sections every player can scroll to (ShopVisits: "All tabs"). The Starter Pack's is not one, as it leaves.
function ShopPageRules.always(isOn: IsOn, catPass: boolean): { string }
	local out: { string } = {}
	for _, id in orderOf(isOn) do
		local there = if id == StoreTabRules.FIRST
			then false
			elseif id == "CatPass" then catPass
			elseif id == LooksPackRules.TAB then isOn(LooksPackRules.FLAG)
			elseif id == "Codes" then isOn(StoreTabRules.CODES_FLAG)
			else true
		if there then
			table.insert(out, id)
		end
	end
	return out
end

-- A card's look: its two colours, and the big picture drawn for it (issue 4753; its x2 or +1 is in the picture).
-- No green, which is the buy button's, and no purple.
export type Look = { top: string, bottom: string, icon: string?, edge: string? } -- edge: "gold" or "rainbow"

local BLUE_TOP, BLUE_BOTTOM = "58B7FF", "2476E8"
local PINK_TOP, PINK_BOTTOM = "FF7EB0", "E23B7A"
local TEAL_TOP, TEAL_BOTTOM = "2CC7C9", "148A9E"
local LOOKS: { [string]: Look } = {
	StarterPack = { top = "FFE98F", bottom = "FFB52E", icon = "ShopCardStarterPet", edge = "gold" },
	CatPass = { top = "3D5BC4", bottom = "1F2F7D", icon = "ShopCardCatPass1", edge = "gold" },
	AllPasses = { top = "E8384F", bottom = "A81737", icon = "ShopCardEveryPass", edge = "rainbow" },
	DoubleCoins = { top = BLUE_TOP, bottom = BLUE_BOTTOM, icon = "ShopCardCoins2x" },
	TripleCoins = { top = "FF8A5C", bottom = "E8443A", icon = "ShopCardCoins3x" },
	QuadCoins = { top = "FFB347", bottom = "F0761A", icon = "ShopCardCoins4x" },
	SecondPetSlot = { top = PINK_TOP, bottom = PINK_BOTTOM, icon = "ShopCardPetSlot2" },
	Lou = { top = BLUE_TOP, bottom = BLUE_BOTTOM, icon = "ShopCardExtraWorker" },
	GoldenSponge = { top = TEAL_TOP, bottom = TEAL_BOTTOM, icon = "ShopCardGoldenSponge" },
	ThankYou = { top = "FF9AB8", bottom = "E85586", icon = "ShopCardThankYou" },
	StylishPack = { top = PINK_TOP, bottom = PINK_BOTTOM, icon = "ShopCardPackStylish" },
	RoyalPack = { top = "E8504F", bottom = "B3202F", icon = "ShopCardPackRoyal" },
	AdventurePack = { top = TEAL_TOP, bottom = TEAL_BOTTOM, icon = "ShopCardPackAdventure" },
	DreamyPack = { top = "7CC8FF", bottom = "3F86E0", icon = "ShopCardPackDreamy" },
}
local PLAIN: Look = { top = "FFB347", bottom = "F0761A" }

function ShopPageRules.lookOf(key: string): Look
	return LOOKS[key] or PLAIN
end

-- Which sections have half of what can show of them inside the view from `from` to `to`: a section taller than the view
-- counts once it fills half the view. `tops` and `heights` are the sections' own, top to bottom, in the view's px.
function ShopPageRules.inView(
	tops: { number },
	heights: { number },
	from: number,
	to: number
): { boolean }
	local out: { boolean } = {}
	for index, top in tops do
		local high = heights[index]
		local shows = math.min(top + high, to) - math.max(top, from)
		out[index] = shows > 0 and shows >= math.min(high, to - from) / 2
	end
	return out
end

-- The section a controller starts on with the view from `from` to `to`: the first one in view, else the one at its top.
function ShopPageRules.startAt(
	tops: { number },
	heights: { number },
	from: number,
	to: number
): number
	local shows = ShopPageRules.inView(tops, heights, from, to)
	return table.find(shows, true) or (ShopPageRules.anchor(tops, from))
end

-- The section at the view's top edge `from` (its index, 1 at the least) and how far into it the edge stands.
function ShopPageRules.anchor(tops: { number }, from: number): (number, number)
	local index = 1
	for at, top in tops do
		if top <= from then
			index = at
		end
	end
	return index, from - (tops[index] or 0)
end

return table.freeze(ShopPageRules)
