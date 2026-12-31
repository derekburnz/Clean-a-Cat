--!strict
-- CosmeticsViewRules: what the Cosmetics window shows (switch cosmeticsMenu, issue 2195; Derek, 2026-12-08: "we will
-- also need a cosmetic/skins menu", reference ref-19). One small round HUD button opens it; nothing opens it by
-- itself. Two tabs, Pet outfits and Spa looks, each a grid of every outfit or look the game has (PassWearRules.ITEMS):
--   on      the one the player has on: a gold edge and a tick; a tap takes it off
--   owned   a tap puts it on
--   locked  a lock over a dark picture, and where it comes from as a picture: the CatPass paw (free or paid track)
--           or the Winter Bells bell with its bell price. Nothing here is sold for Robux or by chance.
-- The top line is the collection bonus (CollectionRules.header, switch collectionBonus): the luck now, what each
-- look adds and the next milestone; with that switch off only the count owned.
-- Wearing goes through the one wear path there is (PassWearRules.REMOTE, PassWearService), which puts on only what
-- the save owns; these rules only decide what a tap asks for. Pure, so tests/specs/CosmeticsViewRules.spec.luau
-- covers it.
-- (patternLooks, issue 2997) The pattern looks are the one thing this window sells: a locked one shows the coin and
-- its coin price, and a tap on it asks to buy it (`buy`, PatternLookRules.REMOTE through CosmeticsController). With
-- the switch off they are not listed at all.
-- (cosmeticCrates, issue 4743) A look the Cosmetic Crate holds shows that crate as where it comes from, no bell price;
-- the advent star is listed locked too, since it can be won again.
local AdventRules = require(script.Parent:WaitForChild("AdventRules"))
local CatPassRules = require(script.Parent:WaitForChild("CatPassRules"))
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local CollectionRules = require(script.Parent:WaitForChild("CollectionRules"))
local CosmeticCrateRules = require(script.Parent:WaitForChild("CosmeticCrateRules"))
local DecorCrateRules = require(script.Parent:WaitForChild("DecorCrateRules"))
local FirstWallRules = require(script.Parent:WaitForChild("FirstWallRules"))
local PassWearRules = require(script.Parent:WaitForChild("PassWearRules"))
local PatternLookRules = require(script.Parent:WaitForChild("PatternLookRules"))
local PawLess = require(script.Parent:WaitForChild("PawLess"))
local RoofLookRules = require(script.Parent:WaitForChild("RoofLookRules"))

local CosmeticsViewRules = {}

CosmeticsViewRules.FLAG = "cosmeticsMenu"
CosmeticsViewRules.WINDOW = "Cosmetics"
CosmeticsViewRules.TITLE = "Looks"
CosmeticsViewRules.ICON = "Bow" -- the HUD button and the window's badge
CosmeticsViewRules.LOCK_ICON = "Lock"
CosmeticsViewRules.ON_ICON = "Check"
CosmeticsViewRules.PASS_ICON = "Paw" -- comes from the CatPass
-- (pawLess) the CatPass's picture: the ticket with the switch on, the paw while off
function CosmeticsViewRules.passIcon(): string
	return PawLess.swap(CosmeticsViewRules.PASS_ICON, "pass")
end
CosmeticsViewRules.BELL_ICON = "WinterBell" -- comes from the Winter Bells shop
-- (switch eventGacha, PR 2209) With the snow globe on, the fixed price bell shop is closed: a Winter Bells item comes
-- from the globe's rolls (GLOBE_ICON, no price), or for a featured one from shards (SHARD_ICON and its shard price).
CosmeticsViewRules.GACHA_FLAG = "eventGacha"
CosmeticsViewRules.GLOBE_ICON = "GachaGlobe"
CosmeticsViewRules.SHARD_ICON = "GachaShard"

-- (petAccessories, issue 2995) A tab may hold several kinds (`kinds`): the Accessories tab holds the face and back
-- accessories, each tile keeping its own kind, so a tap wears it in its own slot. Shown only with that switch on.
export type Tab = { kind: string, icon: string, say: string, kinds: { string }? }
CosmeticsViewRules.ACCESSORY_TAB = "accessory"
CosmeticsViewRules.ACCESSORY_FLAG = PassWearRules.ACCESSORY_FLAG
CosmeticsViewRules.TABS = table.freeze({
	table.freeze({ kind = PassWearRules.OUTFIT, icon = "Pets", say = "Pet outfits" }),
	table.freeze({ kind = PassWearRules.THEME, icon = "ThemeMint", say = "Spa looks" }),
}) :: { Tab }
CosmeticsViewRules.TABS_ACCESSORIES = table.freeze({
	CosmeticsViewRules.TABS[1],
	table.freeze({
		kind = CosmeticsViewRules.ACCESSORY_TAB,
		icon = "OutfitRoundSpecs",
		say = "Pet accessories",
		kinds = table.freeze({ PassWearRules.FACE, PassWearRules.BACK }),
	}),
	CosmeticsViewRules.TABS[2],
}) :: { Tab }

-- The window's tabs now: `accessories` is the switch petAccessories.
function CosmeticsViewRules.tabsNow(accessories: boolean): { Tab }
	return if accessories then CosmeticsViewRules.TABS_ACCESSORIES else CosmeticsViewRules.TABS
end

-- (spaDecorTab, issue 3724; Derek 2026-12-21: "spa decor tab maybe should be moved to its own tab in upgrades instead
-- of pet menu doesnt really fit") The spa looks leave the Looks window for a Spa decor window of their own, a tab of
-- Upgrades; Looks keeps the pets' tabs, so each has one way in. (issue 3768: "certain decor should have its own tabs
-- like lights/wallpaper/roof/counter") The Spa decor window's tabs are groups of the spa looks (and the sign trims
-- the Looks window listed with them), each tab kind DECOR_PREFIX .. group, shown only while it has a look in it.
CosmeticsViewRules.SPA_FLAG = "spaDecorTab"
CosmeticsViewRules.SPA_WINDOW = "SpaDecor"
CosmeticsViewRules.SPA_TITLE = "Spa decor"
CosmeticsViewRules.SPA_ICON = CosmeticsViewRules.TABS[2].icon
CosmeticsViewRules.DECOR_PREFIX = "decor:"
CosmeticsViewRules.DECOR_GROUPS = table.freeze({
	table.freeze({ key = "walls", say = "Walls" }),
	table.freeze({ key = "counter", say = "Counter" }),
	table.freeze({ key = "lights", say = "Lights" }),
	table.freeze({ key = "roof", say = "Roof" }),
	table.freeze({ key = "holiday", say = "Holiday" }),
	table.freeze({ key = "sign", say = "Sign" }),
}) :: { { key: string, say: string } }
-- A spa look's group by id; any other spa look is a wall look (colours, wallpapers, the pack spas)
local DECOR_GROUP: { [string]: string } = {
	GingerbreadCounter = "counter",
	StringLights = "lights",
	SnowyRoof = "roof",
	Wreath = "holiday",
	LitTree = "holiday",
	[AdventRules.STAR] = "holiday",
}
for _, id in RoofLookRules.IDS do
	DECOR_GROUP[id] = "roof" -- (roofSplit, issue 3924)
end

-- The Spa decor group of `tile`: a sign trim (a tile of another kind among the spa looks) is "sign"
function CosmeticsViewRules.groupOf(tile: Tile): string
	if tile.kind ~= PassWearRules.THEME then
		return "sign"
	end
	return DECOR_GROUP[tile.id] or "walls"
end

-- (decorOwned, issue 3835; Derek 2026-12-21: "i think using a decor system closer to catchacatcafe is good don't show
-- locked decor items players dont have and only show ones you have") With the switch on a Spa decor group lists only
-- the looks the player has (on or owned) and a group with none is not shown. The coin wallpapers (patternLooks) were
-- sold only from this window, so the ones not bought yet move to a last Shop tab, each with its coin price: a shop, not
-- a locked look. With nothing at all the window shows where decor comes from, as pictures (EMPTY).
CosmeticsViewRules.OWNED_FLAG = "decorOwned"
CosmeticsViewRules.SHOP_GROUP = table.freeze({ key = "shop", say = "Shop" })
CosmeticsViewRules.SHOP_ICON = PatternLookRules.COIN_ICON
function CosmeticsViewRules.emptySay(): string
	local crate = if CosmeticCrateRules.one() then CosmeticCrateRules.NAME else DecorCrateRules.NAME
	return `No decor yet: get it from the CatPass and {crate}s`
end

-- (looksBare, issue 3920; Derek 2026-12-22 on the worn looks and "8 / 14" under the Looks tabs: "i said to remove this
-- area from looks juts adds bloat") The Looks window has no status line.
CosmeticsViewRules.BARE_FLAG = "looksBare"
-- (looksOwned, issue 3921; Derek 2026-12-22: "remove being able to see locked (not owned) styles from the looks area")
-- The Looks window lists only the looks the player has. A coin wallpaper on sale stays while Looks still has the spa
-- looks (spaDecorTab off): this window is the only place that sells it.
CosmeticsViewRules.LOOKS_OWNED_FLAG = "looksOwned"

-- (decorOwned) The pictures of the empty Spa decor window: where decor comes from (the CatPass first, the big one when
-- the window fills its room, then the crate with decor)
function CosmeticsViewRules.emptyPictures(): { string }
	return {
		CosmeticsViewRules.passIcon(),
		if CosmeticCrateRules.one() then CosmeticCrateRules.ICON else DecorCrateRules.ICON,
	}
end

-- (cosmeticCrates) A tab with no look yet: the picture and the words for where looks come from.
function CosmeticsViewRules.noneYet(crate: boolean?): (string, string)
	if crate then
		return CosmeticCrateRules.ICON, "None yet: get looks from Cosmetic Crates"
	end
	return CosmeticsViewRules.passIcon(), "None yet: get looks from the CatPass"
end

-- The tiles of tab `kind` from the window's tiles by kind: a Spa decor group's are its spa looks. `ownedOnly` is the
-- switch decorOwned: a group keeps only the looks on or owned, and the Shop group holds the coin looks not bought yet.
-- `looksOwned` is the switch of that name: a Looks tab keeps only the looks on or owned.
function CosmeticsViewRules.tilesOf(
	tiles: { [string]: { Tile } },
	kind: string,
	ownedOnly: boolean?,
	looksOwned: boolean?
): { Tile }
	if string.sub(kind, 1, #CosmeticsViewRules.DECOR_PREFIX) ~= CosmeticsViewRules.DECOR_PREFIX then
		local looks: { Tile } = tiles[kind] or {}
		if not looksOwned then
			return looks
		end
		local kept: { Tile } = {}
		for _, each in looks do
			if each.state ~= "locked" or each.from == PatternLookRules.COIN_ICON then
				table.insert(kept, each)
			end
		end
		return kept
	end
	local group = string.sub(kind, #CosmeticsViewRules.DECOR_PREFIX + 1)
	local shop = group == CosmeticsViewRules.SHOP_GROUP.key
	local out: { Tile } = {}
	if shop and not ownedOnly then
		return out
	end
	local looks: { Tile } = tiles[PassWearRules.THEME] or {}
	for _, each in looks do
		local locked = each.state == "locked"
		if shop then
			if locked and each.from == PatternLookRules.COIN_ICON then
				table.insert(out, each)
			end
		elseif CosmeticsViewRules.groupOf(each) == group and not (ownedOnly and locked) then
			table.insert(out, each)
		end
	end
	return out
end

-- The tabs window `window` shows now (Looks or Spa decor): `accessories` is the switch petAccessories, `spaOut` the
-- switch spaDecorTab, `tiles` the window's tiles by kind (a group tab shows only with a look in it, its picture the
-- first look's). With spaOut off Looks keeps every tab and Spa decor shows none (it has no way in then).
function CosmeticsViewRules.tabsIn(
	window: string,
	accessories: boolean,
	spaOut: boolean,
	tiles: { [string]: { Tile } },
	ownedOnly: boolean? -- (decorOwned) the switch: only owned looks, and the Shop tab last
): { Tab }
	if window == CosmeticsViewRules.SPA_WINDOW then
		local out: { Tab } = {}
		if not spaOut then
			return out
		end
		for _, group in CosmeticsViewRules.DECOR_GROUPS do
			local kind = CosmeticsViewRules.DECOR_PREFIX .. group.key
			local first = CosmeticsViewRules.tilesOf(tiles, kind, ownedOnly)[1]
			if first then
				table.insert(out, { kind = kind, icon = first.icon, say = group.say })
			end
		end
		local shopKind = CosmeticsViewRules.DECOR_PREFIX .. CosmeticsViewRules.SHOP_GROUP.key
		if CosmeticsViewRules.tilesOf(tiles, shopKind, ownedOnly)[1] then
			table.insert(out, {
				kind = shopKind,
				icon = CosmeticsViewRules.SHOP_ICON,
				say = CosmeticsViewRules.SHOP_GROUP.say,
			})
		end
		return out
	end
	local all = CosmeticsViewRules.tabsNow(accessories)
	if not spaOut then
		return all
	end
	local kept: { Tab } = {}
	for _, each in all do
		if each.kind ~= PassWearRules.THEME then
			table.insert(kept, each)
		end
	end
	return kept
end

-- The tiles of `tab`: its kind's, or each of its kinds' in turn.
function CosmeticsViewRules.tabTiles(
	tab: Tab,
	wear: PassWearRules.State?,
	collection: boolean,
	shards: ((id: string) -> number?)?,
	patterns: boolean?, -- (patternLooks) the switch: the pattern looks are listed only with it on
	now: number?, -- which CatPass season runs (CatPassRules.listed); nil: now
	crate: boolean? -- the switch cosmeticCrates
): { Tile }
	local out: { Tile } = {}
	local kinds: { string } = if tab.kinds then tab.kinds else { tab.kind }
	for _, kind in kinds do
		for _, tile in
			CosmeticsViewRules.tiles(kind, wear, collection, shards, patterns, now, crate)
		do
			table.insert(out, tile)
		end
	end
	return out
end

export type Tile = {
	kind: string,
	id: string,
	icon: string, -- the item's picture (Icons)
	say: string,
	state: "on" | "owned" | "locked",
	from: string, -- where a locked one comes from, as a picture: PASS_ICON, BELL_ICON, GLOBE_ICON, SHARD_ICON or
	-- (patternLooks) PatternLookRules.COIN_ICON or (cosmeticCrates) CosmeticCrateRules.ICON
	fromText: string?, -- the bell, shard or coin price, "400"; nil for the CatPass, the globe and the crate
	short: boolean?, -- (shortEvery, issue 4017) sold for coins, and the player has too few: a red price
	luck: string?, -- what it adds to the collection bonus, "+0.4%", with collectionBonus on; nil when it adds none
	-- (a paid track item, or a Winter Bells item won from Robux: issue 2258)
}

-- The item's picture in Icons: Bells<id> for a Winter Bells item, Outfit<id> or Theme<id> for a CatPass one, and
-- (adventStar, issue 2225) the star's picture for a kept look.
-- (wallLooks, issue 2578) a built look has its build's Shop picture (ShopBuild<id>).
-- (roofSplit, issue 3924) a roof look has a picture of what it hangs (Roof<look>).
CosmeticsViewRules.KEPT_ICON = "Star"
function CosmeticsViewRules.icon(kind: string, id: string): string
	local roof = if kind == PassWearRules.THEME then RoofLookRules.get(id) else nil
	if roof then
		return `Roof{roof.base}`
	end
	if PassWearRules.isBuilt(kind, id) then
		return `ShopBuild{id}`
	end
	if PassWearRules.isChristmas(kind, id) then
		return `Bells{id}`
	end
	if PassWearRules.isKept(kind, id) then
		return CosmeticsViewRules.KEPT_ICON
	end
	return if kind == PassWearRules.THEME then `Theme{id}` else `Outfit{id}`
end

local function counts(kind: string, id: string): boolean
	if PassWearRules.isChristmas(kind, id) then
		return CollectionRules.bellCounts(id)
	end
	return CollectionRules.PASS_FREE[`{kind}:{id}`] == true
end

-- The tiles of tab `kind`, in the window's order: owned ones first (the one on leading), then the locked ones.
-- `wear` is the PassWear state as the server last sent it (nil: everything locked). `collection` is the switch
-- collectionBonus. `shards` is set while eventGacha is on: the shard price of a featured item, nil for the rest.
-- `patterns` is the switch patternLooks: the pattern looks are listed only with it on. `crate` is the switch
-- cosmeticCrates: what the Cosmetic Crate holds comes from it.
function CosmeticsViewRules.tiles(
	kind: string,
	wear: PassWearRules.State?,
	collection: boolean,
	shards: ((id: string) -> number?)?,
	patterns: boolean?,
	now: number?, -- which CatPass season runs (CatPassRules.listed); nil: now
	crate: boolean?
): { Tile }
	local items: { string } = PassWearRules.ITEMS[kind] or {}
	local owned: { string } = if wear then wear.owned[kind] or {} else {}
	local out: { Tile } = {}
	for _, id in items do
		local crated = crate == true and CosmeticCrateRules.lookOf(id) ~= nil
		-- (adventStar) a kept look shows only once owned: no locked tile for a star that can no longer be gotten
		-- (wallLooks, issue 2578) a built look the same: it shows once its build is built
		-- (looksPacks, issue 2361) a pack look the same: the Shop's Packs tab shows what a pack holds, not this window
		if
			(
				(PassWearRules.isKept(kind, id) and not crated)
				or PassWearRules.isBuilt(kind, id)
				or PassWearRules.isPack(kind, id)
				or PassWearRules.isRoof(kind, id) -- (roofSplit) it comes with its look
				-- a CatPass look only while its season runs: nobody can get it before or after (issue 4769)
				or not CatPassRules.listed(id, now)
			) and not table.find(owned, id)
		then
			continue
		end
		local pattern = PassWearRules.isPattern(kind, id)
		if pattern and not patterns then
			continue
		end
		-- (wearSlots, issue 3768) on in any of the kind's slots
		local state: "on" | "owned" | "locked" = if PassWearRules.isOn(wear, kind, id)
			then "on"
			elseif table.find(owned, id) then "owned"
			else "locked"
		if pattern and state == "locked" and not PatternLookRules.sold(id) then
			continue -- (moreWalls) not for sale while its switch is off
		end
		local bells = PassWearRules.isChristmas(kind, id)
		local entry = if bells then ChristmasRules.itemOf(id) else nil
		local from = if bells then CosmeticsViewRules.BELL_ICON else CosmeticsViewRules.passIcon()
		local fromText = if entry then tostring(entry.price) else nil
		if bells and shards then
			local price = shards(id)
			from = if price then CosmeticsViewRules.SHARD_ICON else CosmeticsViewRules.GLOBE_ICON
			fromText = if price then tostring(price) else nil
		end
		if crated then
			from = CosmeticCrateRules.ICON
			fromText = nil
		end
		local look = if pattern then PatternLookRules.get(id) else nil
		if look then
			from = PatternLookRules.COIN_ICON
			fromText = tostring(look.price)
		end
		table.insert(out, {
			kind = kind,
			id = id,
			icon = CosmeticsViewRules.icon(kind, id),
			say = PassWearRules.NAMES[id] or id,
			state = state,
			from = from,
			fromText = fromText,
			-- (issue 2258) one won from Robux is looks only: owned and wearable, with no luck chip
			luck = if collection
					and counts(kind, id)
					and not PassWearRules.isPaid(wear, id)
				then CollectionRules.percent(CollectionRules.PER_ITEM)
				else nil,
		})
	end
	local rank: { [string]: number } = { on = 0, owned = 1, locked = 2 }
	local order: { [string]: number } = {}
	for index, tile in out do
		order[tile.id] = index
	end
	table.sort(out, function(a: Tile, b: Tile): boolean
		if rank[a.state] ~= rank[b.state] then
			return rank[a.state] < rank[b.state]
		end
		return order[a.id] < order[b.id]
	end)
	return out
end

-- What a tap on `tile` asks the server for (PassWearRules.REMOTE's item): NONE to take it off, its id to put it on,
-- nil for a locked one (nothing is sent).
function CosmeticsViewRules.ask(tile: Tile): string?
	if tile.state == "on" then
		return PassWearRules.offAsk(tile.kind, tile.id) -- (wearSlots) names its slot: NONE for the kind's own
	elseif tile.state == "owned" then
		return tile.id
	end
	return nil
end

-- (patternLooks) The look a tap on `tile` asks to buy with coins: a locked pattern look's id, else nil.
function CosmeticsViewRules.buy(tile: Tile): string?
	if tile.state == "locked" and tile.from == PatternLookRules.COIN_ICON then
		return tile.id
	end
	return nil
end

-- (shortEvery, issue 4017) Marks each look sold for coins that `coins` cannot buy yet (the server still checks).
function CosmeticsViewRules.markShort(tiles: { Tile }, coins: number)
	for _, tile in tiles do
		local id = CosmeticsViewRules.buy(tile)
		local look = if id then PatternLookRules.get(id) else nil
		tile.short = if look and coins < look.price then true else nil
	end
end

-- (decorRarity, issue 5337) The rarity of a spa look: the one the Cosmetic Crate gives it. The first crate lists
-- patterned wallpapers as Rare, so all of them are. nil for a look with no rarity (the CatPass, a pack, a sign trim).
CosmeticsViewRules.RARITY_FLAG = "decorRarity"
function CosmeticsViewRules.rarityOf(tile: Tile): string?
	if tile.kind ~= PassWearRules.THEME then
		return nil
	end
	if PassWearRules.isPattern(tile.kind, tile.id) then
		return FirstWallRules.RARITY
	end
	local entry = CosmeticCrateRules.lookOf(tile.id) or CosmeticCrateRules.decorOf(tile.id)
	return if entry then entry.rarity else nil
end

-- What a screen reader says for a tile.
function CosmeticsViewRules.says(tile: Tile): string
	if tile.state == "on" then
		return `{tile.say}, on. Tap to take it off`
	elseif tile.state == "owned" then
		return `{tile.say}. Tap to put it on`
	end
	if tile.from == PatternLookRules.COIN_ICON then
		if tile.short then
			return `{tile.say}, {tile.fromText} coins. Not enough coins yet`
		end
		return `{tile.say}, {tile.fromText} coins. Tap to buy`
	end
	local where = if tile.from == CosmeticsViewRules.GLOBE_ICON
		then "the snow globe"
		elseif
			tile.from == CosmeticsViewRules.SHARD_ICON
		then `the snow globe, {tile.fromText} shards`
		elseif tile.from == CosmeticCrateRules.ICON then "a Cosmetic Crate"
		elseif tile.fromText then `the Winter Bells shop, {tile.fromText} bells`
		else "the CatPass"
	return `{tile.say}, locked. From {where}`
end

-- (looksEasy, issue 3602; Derek 2026-12-19: "make the looks menu a little more clear and easy to navigate can look at
-- catch a cat cafe repo (decor part) for ideas") What Catch a Cat Cafe's decor cards did well: every card says what a
-- tap does in one word on a pill, a line over the grid says what is in use, and a quick chip narrows the grid.
CosmeticsViewRules.EASY_FLAG = "looksEasy"
CosmeticsViewRules.FILTERS = table.freeze({ "all", "mine" })
CosmeticsViewRules.FILTER_WORDS =
	table.freeze({ all = "All", mine = "Mine" }) :: { [string]: string }

export type Action = {
	icon: string?, -- the pill's picture: the tick, the coin, the CatPass paw, the bell ...
	word: string, -- what a tap does ("Wear", "Use", "Take off") or where a locked look comes from
	-- gold (worn), green (a tap wears it), green (a tap buys it), red (too few coins to buy it yet), dark
	tone: "on" | "go" | "buy" | "short" | "locked",
}

-- The pill at the foot of `tile`. A spa look is used and removed, a pet's look worn and taken off.
function CosmeticsViewRules.action(tile: Tile): Action
	local wall = tile.kind == PassWearRules.THEME
	if tile.state == "on" then
		return {
			icon = CosmeticsViewRules.ON_ICON,
			word = if wall then "Remove" else "Take off",
			tone = "on",
		}
	elseif tile.state == "owned" then
		return { icon = nil, word = if wall then "Use" else "Wear", tone = "go" }
	end
	if tile.from == PatternLookRules.COIN_ICON then
		return {
			icon = tile.from,
			word = tile.fromText or "Buy",
			tone = if tile.short then "short" else "buy",
		}
	end
	local word = if tile.fromText
		then tile.fromText
		elseif tile.from == CosmeticsViewRules.GLOBE_ICON then "Globe"
		elseif tile.from == CosmeticCrateRules.ICON then "Crate"
		else "CatPass"
	return { icon = tile.from, word = word, tone = "locked" }
end

-- The tiles `filter` keeps: "mine" the worn and owned ones, anything else every tile. Order kept.
function CosmeticsViewRules.filter(tiles: { Tile }, filter: string): { Tile }
	if filter ~= "mine" then
		return tiles
	end
	local out: { Tile } = {}
	for _, tile in tiles do
		if tile.state ~= "locked" then
			table.insert(out, tile)
		end
	end
	return out
end

export type Status = {
	on: { Tile }, -- the worn ones (the Accessories tab can hold a face and a back look)
	owned: number, -- worn or owned
	total: number,
	say: string,
}

-- The line over the grid: what is in use and how many of the tab are owned.
function CosmeticsViewRules.status(tiles: { Tile }): Status
	local on: { Tile } = {}
	local owned = 0
	for _, tile in tiles do
		if tile.state == "on" then
			table.insert(on, tile)
		end
		if tile.state ~= "locked" then
			owned += 1
		end
	end
	local names: { string } = {}
	for _, tile in on do
		table.insert(names, tile.say)
	end
	local wearing = if #names > 0 then `On: {table.concat(names, " and ")}` else "Nothing on"
	return { on = on, owned = owned, total = #tiles, say = `{wearing}. {owned} of {#tiles} owned` }
end

-- How many cosmetics the state shows as owned, both kinds.
function CosmeticsViewRules.ownedCount(wear: PassWearRules.State?): number
	local n = 0
	if wear then
		for _, kind in PassWearRules.KINDS do
			local owned: { string } = wear.owned[kind] or {}
			for _, id in owned do
				if not PassWearRules.isRoof(kind, id) then -- (roofSplit) part of the look it comes with
					n += 1
				end
			end
		end
	end
	return n
end

export type Top = {
	icon: string, -- the luck picture, or the window's own with the switch off
	count: number?, -- (looksClear) the looks that count, nil with collectionBonus off
	now: string, -- "+2.4%" with collectionBonus on, the count owned ("5") with it off
	next: number?, -- the next milestone's count, nil with none left or the switch off
	nextText: string?, -- its extra luck, "+1%"
	each: string?, -- what each look adds, "+0.4%"
	say: string,
}

-- The top line. `count` is the Player attribute CollectionRules.COUNT_ATTRIBUTE (nil with collectionBonus off).
function CosmeticsViewRules.top(
	collection: boolean,
	count: unknown,
	wear: PassWearRules.State?
): Top
	if collection and type(count) == "number" then
		local head = CollectionRules.header(count)
		return {
			icon = head.icon,
			count = head.count,
			now = head.now,
			next = head.next,
			nextText = head.nextText,
			each = head.each,
			say = head.say,
		}
	end
	local owned = CosmeticsViewRules.ownedCount(wear)
	return {
		icon = CosmeticsViewRules.ICON,
		count = nil,
		now = tostring(owned),
		next = nil,
		nextText = nil,
		each = nil,
		say = `{owned} looks owned`,
	}
end

return table.freeze(CosmeticsViewRules)
