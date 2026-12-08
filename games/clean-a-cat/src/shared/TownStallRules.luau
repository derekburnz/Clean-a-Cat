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
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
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
	uses: { { item: string, uses: number } },
}

TownStallRules.BUNDLE_PRICE = 1500
-- Each bundle is worth more than its price at the shop's prices (switch supplyShop), so it is a fair buy.
TownStallRules.BUNDLES = table.freeze({
	table.freeze({
		id = "WashKit",
		name = "Wash Kit",
		icon = "SupplyShampoo",
		uses = table.freeze({
			table.freeze({ item = SupplyRules.SHAMPOO, uses = 20 }),
			table.freeze({ item = SupplyRules.SOAP, uses = 20 }),
		}),
	}),
	table.freeze({
		id = "LuckyKit",
		name = "Lucky Kit",
		icon = "SupplyBomb",
		uses = table.freeze({
			table.freeze({ item = SupplyRules.BOMB, uses = 3 }),
			table.freeze({ item = SupplyRules.RIBBON, uses = 5 }),
		}),
	}),
	table.freeze({
		id = "SpaKit",
		name = "Spa Kit",
		icon = "SupplyRibbon",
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
	slot: string, -- one of SLOTS
	id: string, -- the pet's kind, the bundle's id or the decor's build id
	price: number, -- coins
	rarity: string?, -- a pet's rarity
}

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

function TownStallRules.bundle(id: string): Bundle?
	for _, bundle in TownStallRules.BUNDLES do
		if bundle.id == id then
			return bundle
		end
	end
	return nil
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
}
export type Stock = { window: number, nextAt: number, items: { Item } }

-- The client's read of a StallStock payload: anything malformed is left out.
function TownStallRules.cleanStock(raw: unknown): Stock
	local out: Stock = { window = 0, nextAt = 0, items = {} }
	if type(raw) ~= "table" then
		return out
	end
	local t = raw :: { [any]: any }
	out.window = if type(t.window) == "number" then t.window else 0
	out.nextAt = if type(t.nextAt) == "number" then t.nextAt else 0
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
			and table.find(TownStallRules.SLOTS, slot) ~= nil
			and type(id) == "string"
			and type(price) == "number"
		then
			table.insert(out.items, {
				slot = slot,
				id = id,
				price = price,
				rarity = if type(entry.rarity) == "string" then entry.rarity else nil,
				bought = entry.bought == true,
				open = entry.open == true,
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
	if offer.slot == TownStallRules.PET then
		return `{offer.id}, a {offer.rarity or "Common"} pet`
	elseif offer.slot == TownStallRules.SUPPLY then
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

return table.freeze(TownStallRules)
