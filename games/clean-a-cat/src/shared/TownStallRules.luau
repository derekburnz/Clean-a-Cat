--!strict
-- TownStallRules: the Travelling Stall on Bubble Square (issue 2050, town-map spec "Travelling Stall"), behind the
-- switch townStall and only while the town ring is placed. A cart with three slots, each selling exactly one thing:
--   pet      one pet from PET_POOL (the crate pets up to Epic; stall only pets join STALL_PETS later), priced by
--            rarity (PET_PRICES)
--   supply   one supply bundle from BUNDLES (fixed uses of spa supplies), BUNDLE_PRICE coins
--   decor    one catalogue decor piece from DECOR_POOL, built at once (no build time, no build slot), at its stall price
-- Nothing is random for the player: what each slot sells comes from the restock window's number, the same on every
-- server, so friends see the same stall and nothing about the stock is stored. A restock every PERIOD seconds from
-- 00:00 UTC on the server clock. Stock is per player: each player may buy each slot once a window (save field
-- `stall`), so children never race each other. Coins only, never Robux; the card shows the restock time, never a
-- countdown. Pure, so tests/specs/TownStallRules.spec.luau covers it; TownStallService holds the remote.
local BuildRules = require(script.Parent:WaitForChild("BuildRules"))
local CatalogueRules = require(script.Parent:WaitForChild("CatalogueRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local PatternLookRules = require(script.Parent:WaitForChild("PatternLookRules"))
local PerkRules = require(script.Parent:WaitForChild("PerkRules"))
local SupplyRules = require(script.Parent:WaitForChild("SupplyRules"))

local TownStallRules = {}

TownStallRules.FLAG = "townStall"
TownStallRules.PERIOD = 3 * 3600 -- seconds between restocks, from 00:00 UTC
TownStallRules.REMOTE = "BuyStallItem" -- (slot, window) client -> server
TownStallRules.STOCK = "StallStock" -- (Stock) server -> client
TownStallRules.WINDOW = "Stall" -- the UI window's name (UI/StallCard)
TownStallRules.SPOT = "Spot_Stall" -- the town's Attachment the stall stands on (TownPropRules)
TownStallRules.REACH = 20 -- studs from the spot a buy is taken; the map's Go puts a player 6 studs off it
TownStallRules.PROMPT = "Prompt" -- the stall model's Attachment that holds the hand prompt
TownStallRules.SLOT_PREFIX = "Slot" -- the stall model's Attachments Slot1 to Slot3, where each slot's picture floats

TownStallRules.PET = "pet"
TownStallRules.SUPPLY = "supply"
TownStallRules.DECOR = "decor"
TownStallRules.SLOTS = table.freeze({ "pet", "supply", "decor" }) :: { string }

-- Pets by rarity (spec: Common 2,000, Uncommon 5,000, Rare 12,000, Epic 30,000; no Legendary at the stall).
TownStallRules.PET_PRICES = table.freeze({
	Common = 2000,
	Uncommon = 5000,
	Rare = 12000,
	Epic = 30000,
}) :: { [string]: number }

-- The crate pets the stall may sell: every normal crate pet up to Epic, rarest last.
local POOL: { string } = {}
for _, rarity in { "Common", "Uncommon", "Rare", "Epic" } do
	local pets: { string } = CrateRules.PETS[rarity] or {}
	for _, pet in pets do
		table.insert(POOL, pet)
	end
end
TownStallRules.PET_POOL = table.freeze(POOL) :: { string }
-- Stall only pets (Model-Agent makes them later): one comes round once every STALL_PET_EVERY windows (about once a
-- day). Empty until their models exist; each must have a rarity in CrateRules and a price in PET_PRICES.
TownStallRules.STALL_PETS = table.freeze({}) :: { string }
TownStallRules.STALL_PET_EVERY = 8

export type Bundle = {
	id: string,
	name: string,
	icon: string, -- the bundle's picture (Icons): its main supply's
	does: string, -- (stallStock) what the kit is for, one short line
	short: string, -- (stallTrim) the same in two or three words, for the trimmed card
	uses: { { item: string, uses: number } },
}

TownStallRules.BUNDLE_PRICE = 1500
-- Each bundle is worth more than its price at the shop's prices (switch supplyShop), so it is a fair buy.
TownStallRules.BUNDLES = table.freeze({
	table.freeze({
		id = "WashKit",
		name = "Wash Kit",
		icon = "SupplyShampoo",
		does = "More coins, quicker washes",
		short = "Coins and speed",
		uses = table.freeze({
			table.freeze({ item = SupplyRules.SHAMPOO, uses = 20 }),
			table.freeze({ item = SupplyRules.SOAP, uses = 20 }),
		}),
	}),
	table.freeze({
		id = "LuckyKit",
		name = "Lucky Kit",
		icon = "SupplyBomb",
		does = "Rare cats, bows pay twice",
		short = "Rare cats and bows",
		uses = table.freeze({
			table.freeze({ item = SupplyRules.BOMB, uses = 3 }),
			table.freeze({ item = SupplyRules.RIBBON, uses = 5 }),
		}),
	}),
	table.freeze({
		id = "SpaKit",
		name = "Spa Kit",
		icon = "SupplyRibbon",
		does = "A bit of every supply",
		short = "Every supply",
		uses = table.freeze({
			table.freeze({ item = SupplyRules.SHAMPOO, uses = 10 }),
			table.freeze({ item = SupplyRules.SOAP, uses = 10 }),
			table.freeze({ item = SupplyRules.RIBBON, uses = 10 }),
			table.freeze({ item = SupplyRules.BOMB, uses = 1 }),
		}),
	}),
}) :: { Bundle }

-- Catalogue decor the stall builds at once (spec: decor 3,000 to 8,000). Only the long builds: the stall's worth is
-- skipping the wait and the build slot, so a short cheap build is not sold here for more than the Build window asks.
TownStallRules.DECOR_PRICES = table.freeze({
	FishTank = 3000, -- an 8 h build
	Chandelier = 8000, -- a 4 h build, 7,500 or 15,000 in the Build window
}) :: { [string]: number }
TownStallRules.DECOR_POOL = table.freeze({ "FishTank", "Chandelier" }) :: { string }

export type Offer = {
	slot: string, -- one of SLOTS (or STOCK_SLOTS with stallStock)
	id: string, -- the pet's kind, the bundle's id, the decor's build id, the crate's kind or DECOR_CRATE
	price: number, -- coins
	rarity: string?, -- a pet's rarity
	kind: string?, -- (stallStock) what it is: PET, SUPPLY, DECOR, CRATE or DECOR_CRATE; nil is the slot's own
	left: number?, -- (stallStock) how many one player may buy this window; nil is one
}

-- What an offer is: its kind, or (the first stall) its slot.
function TownStallRules.kindOf(offer: { slot: string, kind: string? }): string
	return offer.kind or offer.slot
end

-- The restock window `now` falls in, and the os.time() the next one starts.
function TownStallRules.window(now: number): number
	return math.floor(now / TownStallRules.PERIOD)
end

function TownStallRules.nextAt(window: number): number
	return (window + 1) * TownStallRules.PERIOD
end

-- A fixed spread of (window, slot) over 1..n: the same on every server and every client, never stored.
function TownStallRules.pick(window: number, slot: number, n: number): number
	if n <= 1 then
		return 1
	end
	local m = 2147483647
	local h = (math.abs(math.floor(window)) * 7919 + slot * 104729 + 1) % m
	h = (h * 48271) % m
	h = (h * 48271) % m
	return h % n + 1
end

local function petFor(window: number): string?
	local stallPets = TownStallRules.STALL_PETS
	if #stallPets > 0 and window % TownStallRules.STALL_PET_EVERY == 0 then
		return stallPets[TownStallRules.pick(window, 11, #stallPets)]
	end
	local pool = TownStallRules.PET_POOL
	if #pool == 0 then
		return nil
	end
	return pool[TownStallRules.pick(window, 1, #pool)]
end

-- What slot `slot` sells in `window`, or nil when its feature's switch is off (pets, spaSupplies, the decor's build).
function TownStallRules.offer(window: number, slot: string, isOn: (string) -> boolean): Offer?
	if slot == TownStallRules.PET then
		if not isOn(CrateRules.FLAG) then
			return nil
		end
		local pet = petFor(window)
		if pet == nil then
			return nil
		end
		local rarity: string? = CrateRules.rarityOf(pet)
		local price: number? = if rarity then TownStallRules.PET_PRICES[rarity] else nil
		if rarity == nil or price == nil then
			return nil
		end
		local offer: Offer = { slot = slot, id = pet, price = price, rarity = rarity }
		return offer
	elseif slot == TownStallRules.SUPPLY then
		if not isOn(SupplyRules.FLAG) then
			return nil
		end
		local bundles = TownStallRules.BUNDLES
		local bundle = bundles[TownStallRules.pick(window, 2, #bundles)]
		return { slot = slot, id = bundle.id, price = TownStallRules.BUNDLE_PRICE }
	elseif slot == TownStallRules.DECOR then
		local shown: { string } = {}
		for _, id in TownStallRules.DECOR_POOL do
			if BuildRules.shown(id, isOn) then
				table.insert(shown, id)
			end
		end
		if #shown == 0 then
			return nil
		end
		local id = shown[TownStallRules.pick(window, 3, #shown)]
		return { slot = slot, id = id, price = TownStallRules.DECOR_PRICES[id] }
	end
	return nil
end

-- Every slot's offer in `window`, in SLOTS order; a slot whose feature is off is left out.
function TownStallRules.offers(window: number, isOn: (string) -> boolean): { Offer }
	local out: { Offer } = {}
	for _, slot in TownStallRules.SLOTS do
		local offer = TownStallRules.offer(window, slot, isOn)
		if offer then
			table.insert(out, offer)
		end
	end
	return out
end

-- (switch washKitMore, issue 3820) The Wash Kit with 25 Shampoo and 25 Soap: 1,650 coins of items at the Shop's
-- supplyShop prices for its 1,500, a real deal (the 20 and 20 kit was 1,320 of items). TownStallRules.bundle gives it
-- in place of the Wash Kit while the switch is on, so the card, its words and the server's grant always agree.
TownStallRules.WASH_KIT_FLAG = "washKitMore"
TownStallRules.WASH_KIT_MORE = (function(): Bundle
	-- the Wash Kit itself with more uses, so every other field stays the kit's own
	local more: any = table.clone(TownStallRules.BUNDLES[1] :: any)
	assert(more.id == "WashKit", "TownStallRules: BUNDLES[1] is the Wash Kit")
	more.uses = table.freeze({
		table.freeze({ item = SupplyRules.SHAMPOO, uses = 25 }),
		table.freeze({ item = SupplyRules.SOAP, uses = 25 }),
	})
	return table.freeze(more) :: any
end)()

function TownStallRules.bundle(id: string): Bundle?
	if id == TownStallRules.WASH_KIT_MORE.id and LiveFlags.isOn(TownStallRules.WASH_KIT_FLAG) then
		return TownStallRules.WASH_KIT_MORE
	end
	for _, bundle in TownStallRules.BUNDLES do
		if bundle.id == id then
			return bundle
		end
	end
	for _, entry in TownStallRules.BOXES do -- (marketMore)
		if entry.id == id then
			return entry
		end
	end
	return nil
end

-- (switch marketFree, issue 4172; Derek 2026-12-23: "for the go to market goal add a get item from market (make first
-- item a scripted free one)") A player's first Market item is free and always the same: the Wash Kit, nothing random.
-- While the save has not taken it (the save's top level marketFree) the stock the server sends starts with one
-- more card in slot FREE_SLOT at no coins, and BuyStallItem(FREE_SLOT, window) gives it, once per player for good.
-- Only on the stock stall, and only while kits are in the game (spaSupplies). The goal "Visit the Market" then reads
-- "Get a free Market item" and is done by taking it (GuideRules.MARKET_FREE).
TownStallRules.FREE_FLAG = "marketFree"
TownStallRules.FREE_SLOT = "free"
TownStallRules.FREE_ITEM = "WashKit" -- one of BUNDLES
TownStallRules.FREE_WORD = "FREE"

-- Whether the free first item is in the game under the switches `isOn`.
function TownStallRules.freeOn(isOn: (string) -> boolean): boolean
	return isOn(TownStallRules.FREE_FLAG)
		and isOn(TownStallRules.FLAG)
		and isOn("stallStock") -- STOCK_FLAG
		and isOn(SupplyRules.FLAG)
end

-- The free first item's offer.
function TownStallRules.freeOffer(): Offer
	return {
		slot = TownStallRules.FREE_SLOT,
		id = TownStallRules.FREE_ITEM,
		price = 0,
		kind = "supply", -- SUPPLY
		left = 1,
	}
end

export type Record = { window: number, bought: { string } }

-- The save's `stall` read for `window`: the slots bought in it (a record of an older window counts as nothing
-- bought, which is the restock). Anything malformed is an empty record.
function TownStallRules.clean(raw: unknown, window: number): Record
	local out: Record = { window = window, bought = {} }
	if type(raw) ~= "table" then
		return out
	end
	local record = raw :: { [any]: any }
	if record.window ~= window or type(record.bought) ~= "table" then
		return out
	end
	for _, slot in record.bought :: { any } do
		if
			type(slot) == "string"
			and table.find(TownStallRules.SLOTS, slot) ~= nil
			and table.find(out.bought, slot) == nil
		then
			table.insert(out.bought, slot)
		end
	end
	return out
end

-- Whether `slot` may be bought now: the stall open, the slot selling something, not bought this window, the
-- decor not already the player's (`open`) and coins enough.
function TownStallRules.canBuy(
	on: boolean,
	offer: Offer?,
	record: Record,
	coins: number,
	open: boolean
): boolean
	if not on or offer == nil or not open then
		return false
	end
	if table.find(record.bought, offer.slot) ~= nil then
		return false
	end
	return coins >= offer.price
end

-- What the server tells a player about the stall (the StallStock remote): the window, when the next starts, and each
-- slot's offer with whether this player bought it this window and whether it is theirs to buy (a decor piece
-- already built is not).
export type Item = {
	slot: string,
	id: string,
	price: number,
	rarity: string?,
	bought: boolean,
	open: boolean,
	kind: string?, -- (stallStock) the offer's kind
	left: number?, -- (stallStock) how many this player may still buy this window
	pool: { string }?, -- (stallStock) the Decor Crate: the pieces this player may pull, each the same chance
	free: boolean?, -- (marketFree) the player's one free first item: no coins, taken once
}
export type Stock = { window: number, nextAt: number, items: { Item }, stock: boolean? }

-- The client's read of a StallStock payload: anything malformed is left out.
function TownStallRules.cleanStock(raw: unknown): Stock
	local out: Stock = { window = 0, nextAt = 0, items = {} }
	if type(raw) ~= "table" then
		return out
	end
	local t = raw :: { [any]: any }
	out.window = if type(t.window) == "number" then t.window else 0
	out.nextAt = if type(t.nextAt) == "number" then t.nextAt else 0
	out.stock = t.stock == true
	if type(t.items) ~= "table" then
		return out
	end
	for _, entry in t.items :: { any } do
		if type(entry) ~= "table" then
			continue
		end
		local slot, id, price = entry.slot, entry.id, entry.price
		if
			type(slot) == "string"
			and (table.find(TownStallRules.SLOTS, slot) ~= nil or TownStallRules.isStockSlot(slot) or slot == TownStallRules.FREE_SLOT)
			and type(id) == "string"
			and type(price) == "number"
		then
			local kind: string? = nil
			if
				type(entry.kind) == "string"
				and table.find(TownStallRules.KINDS, entry.kind) ~= nil
			then
				kind = entry.kind
			end
			local pool: { string }? = nil
			if type(entry.pool) == "table" then
				local list: { string } = {}
				for _, piece in entry.pool :: { any } do
					if type(piece) == "string" and #list < #TownStallRules.DECOR_CRATE_POOL then
						table.insert(list, piece)
					end
				end
				pool = list
			end
			table.insert(out.items, {
				slot = slot,
				id = id,
				price = price,
				rarity = if type(entry.rarity) == "string" then entry.rarity else nil,
				bought = entry.bought == true,
				open = entry.open == true,
				kind = kind,
				left = if type(entry.left) == "number"
					then math.max(0, math.floor(entry.left))
					else nil,
				pool = pool,
				free = if slot == TownStallRules.FREE_SLOT then true else nil,
			})
		end
	end
	return out
end

-- "Next 15:00" in the viewer's own clock, from the next restock's os.time(); hours and minutes only, never a
-- countdown. `date` is os.date, passed in so the tests can pin it.
function TownStallRules.nextText(nextAt: number, date: ((string, number) -> any)?): string
	local read: (string, number) -> any = date or (os.date :: any)
	local t = read("*t", nextAt) :: { hour: number, min: number }
	return string.format("Next %02d:%02d", t.hour, t.min)
end

-- The words a slot's tile is read by: "Clover, a Common pet", "Wash Kit: 20 Bubble Shampoo, 20 Speedy Soap",
-- "Fish Tank, built at once".
function TownStallRules.say(offer: Offer): string
	local kind = TownStallRules.kindOf(offer)
	if kind == TownStallRules.CRATE then
		return CrateRules.nameOf(offer.id, true, true)
	elseif kind == TownStallRules.DECOR_CRATE then
		return TownStallRules.DECOR_CRATE_NAME
	end
	if kind == TownStallRules.WALLPAPER then
		return `{TownStallRules.nameOf(offer)}, put on your walls`
	elseif kind == TownStallRules.PET then
		return `{offer.id}, a {offer.rarity or "Common"} pet`
	elseif kind == TownStallRules.SUPPLY then
		local bundle = TownStallRules.bundle(offer.id)
		if bundle == nil then
			return offer.id
		end
		local parts: { string } = {}
		for _, entry in bundle.uses do
			local info = SupplyRules.INFO[entry.item]
			table.insert(parts, `{entry.uses} {if info then info.name else entry.item}`)
		end
		return `{bundle.name}: {table.concat(parts, ", ")}`
	end
	local item = BuildRules.ITEMS[offer.id]
	return `{if item then item.name else offer.id}, built at once`
end

-- (switch stallStock, issue 3576) Derek 2026-12-19: "make the traveling stall menu a stock that resets every 5
-- minutes and shows items better and more clearly what they do/are for", "can put crates in them or random decor
-- crates also". With the switch on the stall is a shop stock: a restock every STOCK_PERIOD seconds, six rows
-- (STOCK_SLOTS), each selling one thing with a count a player may buy this window (`left`), the same for everyone on
-- every server and never stored. The rows in order:
--   s1  a pet crate (CRATE): the Bubble Crate, or now and then the Garden or Royal Crate while crateKinds is on.
--       Its chances show on the card before the buy, as every crate's do (monetization-policy).
--   s2  the Decor Crate (DECOR_CRATE): one decor piece from DECOR_CRATE_POOL the player has not built yet, built at
--       once, each such piece with the same chance; the card lists them with their chance before the buy.
--   s3  a pet, as the first stall's pet slot
--   s4  a supply kit, and s5 another one
--   s6  a decor piece built at once, as the first stall's decor slot
-- The random rows (s1, s2) are left out for a player whose PolicyService info restricts paid random items.
TownStallRules.STOCK_FLAG = "stallStock"
TownStallRules.STOCK_PERIOD = 5 * 60
TownStallRules.CRATE = "crate"
TownStallRules.DECOR_CRATE = "decorCrate"
TownStallRules.DECOR_CRATE_NAME = "Decor Crate"
TownStallRules.DECOR_CRATE_ICON = "Crate" -- the plain crate, with a decor piece's picture on its corner
TownStallRules.STOCK_SLOTS = table.freeze({ "s1", "s2", "s3", "s4", "s5", "s6" }) :: { string }
TownStallRules.KINDS =
	table.freeze({ "pet", "supply", "decor", "crate", "decorCrate", "wallpaper" }) :: { string }
TownStallRules.RANDOM_KINDS = table.freeze({ "crate", "decorCrate" }) :: { string }

-- Crate prices in coins, and how often the rarer crates take the crate row.
TownStallRules.CRATE_PRICES = table.freeze({
	normal = 3000,
	garden = 3500,
	good = 9000,
}) :: { [string]: number }
TownStallRules.ROYAL_EVERY = 6 -- about one restock in six sells the Royal Crate
TownStallRules.GARDEN_EVERY = 3 -- of the rest, about one in three the Garden Crate
TownStallRules.DECOR_CRATE_PRICE = 2500
-- Pieces of decor the Decor Crate may build: catalogue decor with a picture, cheap to dear, so a pull can beat its price.
TownStallRules.DECOR_CRATE_POOL = table.freeze({
	"PottedPlants",
	"RugSet",
	"BubbleWallpaper",
	"FishTank",
	"Chandelier",
}) :: { string }
-- How many of each row one player may buy in a window: { least, most }, picked per window.
TownStallRules.STOCK_COUNTS = table.freeze({
	crate = table.freeze({ 1, 3 }),
	decorCrate = table.freeze({ 1, 2 }),
	pet = table.freeze({ 1, 1 }),
	supply = table.freeze({ 1, 3 }),
	decor = table.freeze({ 1, 1 }),
	wallpaper = table.freeze({ 1, 1 }),
}) :: { [string]: { number } }
TownStallRules.MAX_BUYS = 32 -- a window's record never holds more buys than this

-- (switch marketMore, issue 5217; Derek 2026-12-29: "and have more item variety in there") Four more rows under the
-- six, each a kind of thing the stock did not have or a wider pick of one. Coins only, nothing random:
--   m1  a patterned wallpaper (WALLPAPER) at its Looks price, put on at once; one the player has shows as got
--   m2  a box of one supply (BOXES), the bigger pack at a saving
--   m3  a small decor piece (SMALL_DECOR) at the Build window's price, built at once
--   m4  another pet than row s3's
-- A server without these rows drops their slots from the save's record, which is a new record every window anyway.
TownStallRules.MORE_FLAG = "marketMore"
TownStallRules.WALLPAPER = "wallpaper"
TownStallRules.MORE_SLOTS = table.freeze({ "m1", "m2", "m3", "m4" }) :: { string }
-- the switches a pattern look needs (PatternLookService): PatternLookRules, PassWearRules and CatPassRules FLAG
TownStallRules.WALLPAPER_FLAGS =
	table.freeze({ "patternLooks", "passWear", "catPass" }) :: { string }
TownStallRules.SMALL_DECOR = table.freeze({
	"PottedPlants",
	"RugSet",
	"BubbleWallpaper",
	"SpaSign1",
}) :: { string }

local function box(
	id: string,
	name: string,
	icon: string,
	item: string,
	uses: number,
	price: number,
	short: string
): Bundle & { price: number }
	return table.freeze({
		id = id,
		name = name,
		icon = icon,
		does = (SupplyRules.INFO[item] :: any).does,
		short = short,
		uses = table.freeze({ table.freeze({ item = item, uses = uses }) }),
		price = price,
	}) :: any
end
-- Each is about a sixth under the same uses in the Shop's packs (switch supplyShop).
TownStallRules.BOXES = table.freeze({
	box("ShampooBox", "Shampoo Box", "SupplyShampoo", SupplyRules.SHAMPOO, 30, 900, "+25% coins"),
	box("SoapBox", "Soap Box", "SupplySoap", SupplyRules.SOAP, 30, 750, "Quicker washes"),
	box("RibbonBox", "Ribbon Box", "SupplyRibbon", SupplyRules.RIBBON, 15, 750, "Bows pay twice"),
	box("BombBox", "Bomb Box", "SupplyBomb", SupplyRules.BOMB, 6, 3000, "Rare cats"),
}) :: { Bundle & { price: number } }

function TownStallRules.moreOn(isOn: (string) -> boolean): boolean
	return TownStallRules.stockOn(isOn) and isOn(TownStallRules.MORE_FLAG)
end

-- The card's order with the switch on: the new kinds right under the first three cards, so they are in the first view.
TownStallRules.MORE_ORDER =
	table.freeze({ "s1", "s2", "s3", "m1", "m2", "m3", "s4", "s5", "s6", "m4" }) :: { string }

-- Every slot the stock stall sells from under the switches `isOn`, in row order (stockOffer's `row`).
function TownStallRules.stockSlots(isOn: (string) -> boolean): { string }
	local out = table.clone(TownStallRules.STOCK_SLOTS)
	if TownStallRules.moreOn(isOn) then
		for _, slot in TownStallRules.MORE_SLOTS do
			table.insert(out, slot)
		end
	end
	return out
end

function TownStallRules.isStockSlot(slot: unknown): boolean
	return type(slot) == "string"
		and (
			table.find(TownStallRules.STOCK_SLOTS, slot) ~= nil
			or table.find(TownStallRules.MORE_SLOTS, slot) ~= nil
		)
end

function TownStallRules.stockOn(isOn: (string) -> boolean): boolean
	return isOn(TownStallRules.FLAG) and isOn(TownStallRules.STOCK_FLAG)
end

function TownStallRules.period(stock: boolean): number
	return if stock then TownStallRules.STOCK_PERIOD else TownStallRules.PERIOD
end

-- The restock window and the next one's start, with the stock switch's period.
function TownStallRules.windowFor(now: number, stock: boolean): number
	return math.floor(now / TownStallRules.period(stock))
end

function TownStallRules.nextAtFor(window: number, stock: boolean): number
	return (window + 1) * TownStallRules.period(stock)
end

local function count(window: number, row: number, kind: string): number
	local range = TownStallRules.STOCK_COUNTS[kind] or { 1, 1 }
	local low, high = range[1], range[2]
	return low + TownStallRules.pick(window, 20 + row, high - low + 1) - 1
end

local function crateFor(window: number, isOn: (string) -> boolean): string
	local kinds = CrateRules.kindsOn(isOn(CrateRules.KINDS_FLAG), isOn(CrateRules.TYPES_FLAG))
	if kinds then
		if TownStallRules.pick(window, 31, TownStallRules.ROYAL_EVERY) == 1 then
			return CrateRules.ROYAL_KIND
		elseif TownStallRules.pick(window, 32, TownStallRules.GARDEN_EVERY) == 1 then
			return CrateRules.GARDEN_KIND
		end
	end
	return CrateRules.SHOP_KIND
end

-- The Decor Crate's pieces that are in the game now (their build's switches on), before a player's own are taken out.
function TownStallRules.decorCrateShown(isOn: (string) -> boolean): { string }
	local out: { string } = {}
	for _, id in TownStallRules.DECOR_CRATE_POOL do
		if BuildRules.shown(id, isOn) then
			table.insert(out, id)
		end
	end
	return out
end

local function make(slot: string, id: string, price: number, kind: string, rarity: string?): Offer
	return { slot = slot, id = id, price = price, kind = kind, rarity = rarity }
end

-- (marketMore) The patterned wallpapers for sale under the switches, none when the look slot is off.
function TownStallRules.wallpapers(isOn: (string) -> boolean): { string }
	local out: { string } = {}
	for _, flag in TownStallRules.WALLPAPER_FLAGS do
		if not isOn(flag) then
			return out
		end
	end
	for _, id in PatternLookRules.IDS do
		if PatternLookRules.sold(id, isOn) then
			table.insert(out, id)
		end
	end
	return out
end

local function moreOffer(window: number, slot: string, isOn: (string) -> boolean): Offer?
	if slot == "m1" then
		local looks = TownStallRules.wallpapers(isOn)
		if #looks == 0 then
			return nil
		end
		local id = looks[TownStallRules.pick(window, 6, #looks)]
		local look = PatternLookRules.get(id) :: PatternLookRules.Look
		return make(slot, id, look.price, TownStallRules.WALLPAPER)
	elseif slot == "m2" then
		if not isOn(SupplyRules.FLAG) then
			return nil
		end
		local boxes = TownStallRules.BOXES
		local entry = boxes[TownStallRules.pick(window, 7, #boxes)]
		return make(slot, entry.id, entry.price, TownStallRules.SUPPLY)
	elseif slot == "m3" then
		local shown: { Offer } = {}
		-- `offered`, not `shown`: a parked build is shown to those who have it but can not be bought
		local offered = BuildRules.offered(isOn)
		for _, id in TownStallRules.SMALL_DECOR do
			local item = if table.find(offered, id) then BuildRules.item(id, isOn) else nil
			if item and item.price > 0 then
				table.insert(shown, make(slot, id, item.price, TownStallRules.DECOR))
			end
		end
		return if #shown > 0 then shown[TownStallRules.pick(window, 8, #shown)] else nil
	elseif slot == "m4" then
		local first = TownStallRules.offer(window, TownStallRules.PET, isOn)
		local pool = TownStallRules.PET_POOL
		if first == nil or #pool < 2 then
			return nil
		end
		-- another pet than row s3's: a step of 1 to #pool - 1 on from it
		local at = table.find(pool, first.id) or 1
		local id = pool[(at + TownStallRules.pick(window, 9, #pool - 1) - 1) % #pool + 1]
		local rarity = CrateRules.rarityOf(id) :: string
		return make(slot, id, TownStallRules.PET_PRICES[rarity], TownStallRules.PET, rarity)
	end
	return nil
end

-- Row `row` of the stock in `window` (stockSlots), or nil when its feature is off.
function TownStallRules.stockOffer(window: number, row: number, isOn: (string) -> boolean): Offer?
	local slot = TownStallRules.stockSlots(isOn)[row]
	if slot == nil then
		return nil
	end
	local base: Offer? = nil
	if row == 1 then
		if not isOn(CrateRules.FLAG) then
			return nil
		end
		local kind = crateFor(window, isOn)
		base = make(slot, kind, TownStallRules.CRATE_PRICES[kind], TownStallRules.CRATE)
	elseif row == 2 then
		if #TownStallRules.decorCrateShown(isOn) == 0 then
			return nil
		end
		base = make(
			slot,
			TownStallRules.DECOR_CRATE,
			TownStallRules.DECOR_CRATE_PRICE,
			TownStallRules.DECOR_CRATE
		)
	elseif row == 3 then
		local pet = TownStallRules.offer(window, TownStallRules.PET, isOn)
		if pet then
			base = make(slot, pet.id, pet.price, TownStallRules.PET, pet.rarity)
		end
	elseif row == 4 or row == 5 then
		if not isOn(SupplyRules.FLAG) then
			return nil
		end
		local bundles = TownStallRules.BUNDLES
		local first = TownStallRules.pick(window, 2, #bundles)
		local index = first
		if row == 5 and #bundles > 1 then
			-- another kit than row 4's
			index = (first + TownStallRules.pick(window, 5, #bundles - 1) - 1) % #bundles + 1
		end
		base = make(slot, bundles[index].id, TownStallRules.BUNDLE_PRICE, TownStallRules.SUPPLY)
	elseif row == 6 then
		local decor = TownStallRules.offer(window, TownStallRules.DECOR, isOn)
		if decor then
			base = make(slot, decor.id, decor.price, TownStallRules.DECOR)
		end
	else
		base = moreOffer(window, slot, isOn)
	end
	if base == nil then
		return nil
	end
	base.left = count(window, row, base.kind :: string)
	return base
end

-- Every row's offer in `window` (stock switch on), in the card's order; a row whose feature is off is left out.
function TownStallRules.stockOffers(window: number, isOn: (string) -> boolean): { Offer }
	local out: { Offer } = {}
	local rows = TownStallRules.stockSlots(isOn)
	local order: { string } = if TownStallRules.moreOn(isOn)
		then TownStallRules.MORE_ORDER
		else rows
	for _, slot in order do
		local offer = TownStallRules.stockOffer(window, table.find(rows, slot) :: number, isOn)
		if offer then
			table.insert(out, offer)
		end
	end
	return out
end

-- The offer in slot `slot` with the stock switch as `stock`: either stall's.
function TownStallRules.offerFor(
	window: number,
	slot: string,
	isOn: (string) -> boolean,
	stock: boolean
): Offer?
	if stock then
		local row = table.find(TownStallRules.stockSlots(isOn), slot)
		return if row then TownStallRules.stockOffer(window, row, isOn) else nil
	end
	return TownStallRules.offer(window, slot, isOn)
end

function TownStallRules.offersFor(
	window: number,
	isOn: (string) -> boolean,
	stock: boolean
): { Offer }
	return if stock
		then TownStallRules.stockOffers(window, isOn)
		else TownStallRules.offers(window, isOn)
end

function TownStallRules.isRandom(offer: Offer): boolean
	return table.find(TownStallRules.RANDOM_KINDS, TownStallRules.kindOf(offer)) ~= nil
end

-- The save's `stall` read for `window` on the stock stall: one entry per buy, so a slot may be there more than once.
-- An older window's record is the restock; anything malformed is an empty record.
function TownStallRules.cleanBuys(raw: unknown, window: number): Record
	local out: Record = { window = window, bought = {} }
	if type(raw) ~= "table" then
		return out
	end
	local record = raw :: { [any]: any }
	if record.window ~= window or type(record.bought) ~= "table" then
		return out
	end
	for _, slot in record.bought :: { any } do
		if #out.bought >= TownStallRules.MAX_BUYS then
			break
		end
		if TownStallRules.isStockSlot(slot) then
			table.insert(out.bought, slot)
		end
	end
	return out
end

-- How many times `slot` is in the record.
function TownStallRules.boughtCount(record: Record, slot: string): number
	local n = 0
	for _, entry in record.bought do
		if entry == slot then
			n += 1
		end
	end
	return n
end

-- How many of `offer` the player may still buy this window.
function TownStallRules.leftFor(offer: Offer, record: Record): number
	return math.max(0, (offer.left or 1) - TownStallRules.boughtCount(record, offer.slot))
end

-- Whether `offer` may be bought now on the stock stall: the stall open, some left, the player's to buy (`open`)
-- and coins enough.
function TownStallRules.canBuyStock(
	on: boolean,
	offer: Offer?,
	record: Record,
	coins: number,
	open: boolean
): boolean
	if not on or offer == nil or not open then
		return false
	end
	if TownStallRules.leftFor(offer, record) <= 0 then
		return false
	end
	return coins >= offer.price
end

-- The Decor Crate's pick from the pieces the player can still get (`pool`), `roll` in [0, 1): each the same chance.
function TownStallRules.decorPick(pool: { string }, roll: number): string?
	if #pool == 0 then
		return nil
	end
	return pool[math.clamp(math.floor(roll * #pool) + 1, 1, #pool)]
end

-- One short line a child can read on what the item is for. `big` is the bigSteps switch (a pet's tips); `held` the
-- decorCrates switch.
function TownStallRules.does(offer: Offer, big: boolean?, held: boolean?): string
	local kind = TownStallRules.kindOf(offer)
	if kind == TownStallRules.PET then
		local lines = PerkRules.lines(offer.id, 1, big)
		return if #lines > 0 then `Pet helper: {lines[1]}` else "Pet helper"
	elseif kind == TownStallRules.CRATE then
		return "Open it for a pet helper"
	elseif kind == TownStallRules.DECOR_CRATE then
		-- (decorCrates, issue 3582) `held`: the crate goes to the Crates window to open there
		return if held then "Open it for a surprise decor" else "A surprise decor, built at once"
	elseif kind == TownStallRules.SUPPLY then
		local bundle = TownStallRules.bundle(offer.id)
		return if bundle then bundle.does else "Spa supplies"
	end
	if kind == TownStallRules.WALLPAPER then
		return "A new look for your spa walls"
	end
	local perk = CatalogueRules.PERKS[offer.id]
	return if perk then `Built at once: {perk.say}` else "Built at once"
end

-- The kit's contents as short words ("20 Shampoo, 20 Soap"), nil for anything else.
function TownStallRules.contents(offer: Offer): string?
	if TownStallRules.kindOf(offer) ~= TownStallRules.SUPPLY then
		return nil
	end
	local bundle = TownStallRules.bundle(offer.id)
	if bundle == nil then
		return nil
	end
	local parts: { string } = {}
	for _, entry in bundle.uses do
		local info = SupplyRules.INFO[entry.item]
		local name = if info then info.name else entry.item
		-- the last word only ("Shampoo", "Soap", "Ribbon", "Bomb"), so four fit on a card
		local short = string.match(name, "(%a+)$") or name
		table.insert(parts, `{entry.uses} {short}`)
	end
	return table.concat(parts, ", ")
end

-- The item's name on its card ("Bubble Crate", "Clover", "Wash Kit", "Fish Tank").
function TownStallRules.nameOf(offer: Offer, crateName: ((string) -> string)?): string
	local kind = TownStallRules.kindOf(offer)
	if kind == TownStallRules.CRATE then
		return if crateName then crateName(offer.id) else CrateRules.nameOf(offer.id)
	elseif kind == TownStallRules.DECOR_CRATE then
		return TownStallRules.DECOR_CRATE_NAME
	elseif kind == TownStallRules.PET then
		return offer.id
	elseif kind == TownStallRules.SUPPLY then
		local bundle = TownStallRules.bundle(offer.id)
		return if bundle then bundle.name else offer.id
	elseif kind == TownStallRules.WALLPAPER then
		local look = PatternLookRules.get(offer.id)
		return if look then look.name else offer.id
	end
	local item = BuildRules.ITEMS[offer.id]
	return if item then item.name else offer.id
end

-- "New stock 4:05": the time to the next restock, minutes and seconds (the stock stall only).
function TownStallRules.leftText(seconds: number): string
	local s = math.max(0, math.floor(seconds))
	return string.format("New stock %d:%02d", s // 60, s % 60)
end

-- (switch stallTrim, issue 3757; Derek 2026-12-21: "way 2 much text and 2 big of text in traveling stall items and
-- odds don't need to be shown") The trimmed card: picture, name, this one short line and the price. The chances move
-- behind the card's Odds button (rule 9: one tap away, before any buy).
TownStallRules.TRIM_FLAG = "stallTrim"
TownStallRules.OFF_LEAST = 5 -- percent: a smaller saving shows no "off" badge

local function pct(share: number): string
	return `{math.floor(share * 100 + 0.5)}%`
end

-- The card's one short line, a few words: "+20% tips", "Random pet", "Every supply".
function TownStallRules.short(offer: Offer, big: boolean?): string
	local kind = TownStallRules.kindOf(offer)
	if kind == TownStallRules.PET then
		local lines = PerkRules.lines(offer.id, 1, big)
		return if #lines > 0 then lines[1] else "Pet helper"
	elseif kind == TownStallRules.CRATE then
		return "Random pet"
	elseif kind == TownStallRules.DECOR_CRATE then
		return "Random decor"
	elseif kind == TownStallRules.SUPPLY then
		local bundle = TownStallRules.bundle(offer.id)
		return if bundle then bundle.short else "Spa supplies"
	elseif kind == TownStallRules.WALLPAPER then
		return "New spa walls"
	end
	-- decor: its bonus in the fewest words, the same perk TownStallRules.does reads
	local perk: any = CatalogueRules.PERKS[offer.id]
	if perk then
		if type(perk.tips) == "number" and perk.tips > 0 then
			return `+{pct(perk.tips)} tips`
		elseif type(perk.patience) == "number" and perk.patience > 0 then
			return `+{pct(perk.patience)} patience`
		end
	end
	return "Spa decor"
end

-- (Derek 2026-12-21: "things like lucky kit that gives items cheaper show the % off like 30% off!") A supply kit's
-- true saving against buying the same uses in packs at the Shop's prices (SupplyRules.info with the supplyShop switch
-- as `bigShop`), rounded down so it never claims more than it saves: "29% off!". Nil when the kit saves under
-- OFF_LEAST percent, costs more, or holds an item the Shop does not sell (no honest price to compare).
function TownStallRules.offPercent(offer: Offer, bigShop: boolean?): number?
	if TownStallRules.kindOf(offer) ~= TownStallRules.SUPPLY or offer.price <= 0 then
		return nil
	end
	local bundle = TownStallRules.bundle(offer.id)
	if bundle == nil then
		return nil
	end
	local worth = 0
	for _, entry in bundle.uses do
		local info = SupplyRules.info(entry.item, bigShop)
		local packPrice, pack = if info then info.price else nil, if info then info.pack else nil
		if packPrice == nil or pack == nil or pack <= 0 then
			return nil
		end
		worth += entry.uses * packPrice / pack
	end
	if worth <= offer.price then
		return nil
	end
	local off = math.floor((1 - offer.price / worth) * 100)
	return if off >= TownStallRules.OFF_LEAST then off else nil
end

function TownStallRules.offText(offer: Offer, bigShop: boolean?): string?
	local off = TownStallRules.offPercent(offer, bigShop)
	return if off then `{off}% off!` else nil
end

return table.freeze(TownStallRules)
