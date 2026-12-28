--!strict
-- SupplyRules: spa supplies, items that are used up (switch spaSupplies, issues 1571 and 1615; Derek 2026-12-03: "the
-- idea behind having products that have uses might be a good idea also can help vary rewards we give for things like
-- quests throughout the game"). A player holds uses of each item, readies one, and it is spent only when it does its
-- job:
--   Bubble Shampoo      +25% coins on the next cat washed by hand
--   Speedy Soap         the hand steps of the next hand wash go 30% quicker (on top of every cap, that wash only)
--   Silk Ribbon         the next bow's coins twice (reward only, never sold)
--   Catnip Bubble Bomb  the next customer brings a Rare cat or better, by the normal chances among those
-- Bought with coins only, in packs, at fixed prices; nothing here is random or costs Robux. None of them touches
-- helpers or crates. Pure, so the tests cover it; SupplyService holds the remotes and SpaService spends the uses.
local SaveKeep = require(script.Parent:WaitForChild("SaveKeep"))

local SupplyRules = {}

SupplyRules.FLAG = "spaSupplies"
SupplyRules.MAX = 99 -- uses of one item a save holds at most

SupplyRules.SHAMPOO = "BubbleShampoo"
SupplyRules.SOAP = "SpeedySoap"
SupplyRules.RIBBON = "SilkRibbon"
SupplyRules.BOMB = "CatnipBomb"
SupplyRules.ITEMS = table.freeze({
	SupplyRules.SHAMPOO,
	SupplyRules.SOAP,
	SupplyRules.RIBBON,
	SupplyRules.BOMB,
}) :: { string }

SupplyRules.COINS = 0.25 -- Bubble Shampoo: the share of the wash's coins it adds
SupplyRules.SPEED = 0.3 -- Speedy Soap: the share quicker the hand steps go
SupplyRules.BOMB_FROM = "Rare" -- Catnip Bubble Bomb: the least rarity the next customer's cat is

export type Info = {
	name: string,
	does: string, -- what one use does, for the Shop and the tray
	pack: number?, -- uses in a bought pack; nil for an item that is never sold
	price: number?, -- coins for that pack
	worth: number, -- coins one use is paid as when a reward would take a save past MAX
}

-- `worth` is the pack's price per use; the Silk Ribbon has no pack, so its is set here.
local INFO: { [string]: Info } = {
	BubbleShampoo = {
		name = "Bubble Shampoo",
		does = "+25% coins on the next cat you wash",
		pack = 10,
		price = 120,
		worth = 12,
	},
	SpeedySoap = {
		name = "Speedy Soap",
		does = "Your next wash goes 30% quicker",
		pack = 10,
		price = 100,
		worth = 10,
	},
	SilkRibbon = {
		name = "Silk Ribbon",
		does = "Your next bow pays twice",
		worth = 15,
	},
	CatnipBomb = {
		name = "Catnip Bubble Bomb",
		does = "The next customer brings a Rare cat or better",
		pack = 3,
		price = 600,
		worth = 200,
	},
}
for _, info in INFO do
	table.freeze(info)
end
SupplyRules.INFO = table.freeze(INFO)

-- Switch supplyShop (issue 1884, Derek 2026-12-06: "make the purchasing way more expensive these are super low right
-- now, also make it so silk ribbon can be purchased"): packs cost three times as much and the Silk Ribbon is sold,
-- 5 for 300. A use's worth follows its pack's price. `big` is the switch, read by the caller.
SupplyRules.SHOP_FLAG = "supplyShop"
local BIG: { [string]: Info } = {}
for item, info in INFO do
	local pack, price, worth = info.pack, info.price, info.worth
	if item == "SilkRibbon" then
		pack, price, worth = 5, 300, 60
	elseif price and pack then
		price *= 3
		worth = price / pack
	end
	local copy: Info =
		{ name = info.name, does = info.does, pack = pack, price = price, worth = worth }
	BIG[item] = copy
end
for _, info in BIG do
	table.freeze(info)
end
table.freeze(BIG)

-- What a Catnip Bubble Bomb says as it is used up, or nil for nothing (switch bombQuiet, issue 4691: Derek asked twice
-- for this pop-up to go).
SupplyRules.QUIET_FLAG = "bombQuiet"
function SupplyRules.bombWords(isOn: (string) -> boolean): string?
	if isOn(SupplyRules.QUIET_FLAG) then
		return nil
	end
	return `{INFO.CatnipBomb.name}! A rare cat is on the way`
end

-- The item's facts as the switch makes them, or nil for a name that is no item.
function SupplyRules.info(item: string, big: boolean?): Info?
	return if big then BIG[item] else INFO[item]
end

-- Switch shampooFirst (issue 4700, ShampooFirstRules): a save's first pack of Bubble Shampoo costs this many coins, or
-- all the player has when that is less. FIRST_ATTRIBUTE is true on the Player while that pack is still to be bought.
SupplyRules.FIRST_PRICE = 10
SupplyRules.FIRST_ATTRIBUTE = "SupplyFirst"
function SupplyRules.firstPrice(coins: unknown): number
	if type(coins) ~= "number" or coins ~= coins then
		return SupplyRules.FIRST_PRICE
	end
	return math.clamp(math.floor(coins), 0, SupplyRules.FIRST_PRICE)
end

-- Rewards that give uses, each on top of what that reward already pays, never in its place (Design's products.md):
--   dailyAll   the day's last daily quest done, so every daily is
--   weeklyAll  every weekly quest done (with the weekly crate)
--   checkin    the check in card's day CHECKIN_DAY
--   milestone  the Cat Index milestone MILESTONE_KEY
export type Reward = { item: string, uses: number }
SupplyRules.REWARDS = table.freeze({
	dailyAll = table.freeze({ item = SupplyRules.SHAMPOO, uses = 2 }),
	weeklyAll = table.freeze({ item = SupplyRules.SOAP, uses = 3 }),
	checkin = table.freeze({ item = SupplyRules.BOMB, uses = 1 }),
	milestone = table.freeze({ item = SupplyRules.RIBBON, uses = 5 }),
}) :: { [string]: Reward }
SupplyRules.CHECKIN_DAY = 5
SupplyRules.MILESTONE_KEY = "Common.half"

-- The words for a reward as it was paid: `added` uses went into the save and `coins` were paid for the rest
-- (SupplyRules.give). "+2 Bubble Shampoo", "+1 Bubble Shampoo and 12 coins", "+24 coins"; nil when nothing was.
function SupplyRules.rewardText(item: string, added: number, coins: number): string?
	local info = SupplyRules.INFO[item]
	if info == nil then
		return nil
	end
	if added > 0 and coins > 0 then
		return `+{added} {info.name} and {coins} coins`
	elseif added > 0 then
		return `+{added} {info.name}`
	elseif coins > 0 then
		return `+{coins} coins`
	end
	return nil
end

-- Player attributes the tray and the Shop read (the server sets them; nil with the switch off or no save loaded):
-- ATTRIBUTE is every item held as "BubbleShampoo:7,SpeedySoap:3" (items with no uses are left out; "" for none),
-- READY_ATTRIBUTE the ready item's id, and SPEED_ATTRIBUTE the share quicker this wash's hand steps go while a
-- Speedy Soap is on it.
SupplyRules.ATTRIBUTE = "Supplies"
SupplyRules.READY_ATTRIBUTE = "SupplyReady"
SupplyRules.SPEED_ATTRIBUTE = "SupplySpeed"

-- The part of a save this reads and writes. `supplyReady` is "" with nothing ready.
export type Save = { coins: number, supplies: { [string]: number }, supplyReady: string }

function SupplyRules.isItem(raw: unknown): boolean
	return type(raw) == "string" and SupplyRules.INFO[raw] ~= nil
end

-- A stored count as the rules use it: a whole number from 0 to MAX, 0 for anything else.
function SupplyRules.count(supplies: { [string]: number }, item: string): number
	local held: unknown = supplies[item]
	if type(held) ~= "number" or held ~= held or held < 1 then
		return 0
	end
	return math.min(math.floor(held), SupplyRules.MAX)
end

-- Switch supplyStack (issue 1884, Derek 2026-12-06: "make it so you can use multiple supplies at once"; Design-Agent's
-- spec on the issue): any mix may be ready at once, one of each kind. `supplyReady` stays one string and holds the
-- ready names joined by commas ("BubbleShampoo,SpeedySoap"), so there is no new save field; it is cleaned by
-- readyList on every read. With the switch off one item is ready at a time as before, and of a stored mix the
-- first counts.
SupplyRules.STACK_FLAG = "supplyStack"

-- The item names in a ready value (the save's `supplyReady` or READY_ATTRIBUTE): known items only, each once, in
-- ITEMS' order. Anything that is not such a text gives none.
function SupplyRules.readyList(raw: unknown): { string }
	local out: { string } = {}
	if type(raw) ~= "string" or raw == "" then
		return out
	end
	local named: { [string]: boolean } = {}
	for name in string.gmatch(raw, "[^,]+") do
		named[name] = true
	end
	for _, item in SupplyRules.ITEMS do
		if named[item] then
			table.insert(out, item)
		end
	end
	return out
end

-- Every ready item the save still has uses of, in ITEMS' order.
function SupplyRules.readiedAll(save: Save): { string }
	local out: { string } = {}
	for _, item in SupplyRules.readyList(save.supplyReady) do
		if SupplyRules.count(save.supplies, item) > 0 then
			table.insert(out, item)
		end
	end
	return out
end

-- The ready item, or nil: only an item the save still has uses of counts as ready. Of a stored mix, the first.
function SupplyRules.readied(save: Save): string?
	return SupplyRules.readiedAll(save)[1]
end

-- Whether `item` is ready for its job: one of the mix with `stack` (the switch supplyStack), else the one ready item.
function SupplyRules.isReady(save: Save, item: string, stack: boolean?): boolean
	if stack then
		return table.find(SupplyRules.readiedAll(save), item) ~= nil
	end
	return SupplyRules.readied(save) == item
end

-- READY_ATTRIBUTE's value for a save: the mix joined by commas with `stack`, else the one ready item; nil for none.
function SupplyRules.readyText(save: Save, stack: boolean?): string?
	if not stack then
		return SupplyRules.readied(save)
	end
	local all = SupplyRules.readiedAll(save)
	return if #all > 0 then table.concat(all, ",") else nil
end

-- (supplyStack) Readies `item` beside the others (`on` true) or puts only it away (false). True when the save
-- changed. An item with no uses, or anything that is not an item, is not readied.
function SupplyRules.readyOne(save: Save, item: string, on: boolean): boolean
	if not SupplyRules.isItem(item) then
		return false
	end
	local all = SupplyRules.readiedAll(save)
	local at = table.find(all, item)
	if on then
		if at ~= nil or SupplyRules.count(save.supplies, item) <= 0 then
			return false
		end
		table.insert(all, item)
	else
		if at == nil then
			return false
		end
		table.remove(all, at)
	end
	-- readyList puts them back in ITEMS' order on the next read
	save.supplyReady = table.concat(all, ",")
	return true
end

-- Readies `item`, or puts the ready one away for nil. True when the save changed. An item with no uses, or anything
-- that is not an item, is refused and changes nothing.
function SupplyRules.ready(save: Save, item: string?): boolean
	if item == nil then
		if save.supplyReady == "" then
			return false
		end
		save.supplyReady = ""
		return true
	end
	if
		not SupplyRules.isItem(item)
		or SupplyRules.count(save.supplies, item) <= 0
		or save.supplyReady == item
	then
		return false
	end
	save.supplyReady = item
	return true
end

-- Spends one use of `item`. False (and nothing changes) with none held. The last use puts the item away.
function SupplyRules.use(save: Save, item: string): boolean
	if not SupplyRules.isItem(item) then
		return false
	end
	local held = SupplyRules.count(save.supplies, item)
	if held <= 0 then
		return false
	end
	save.supplies[item] = if held > 1 then held - 1 else nil :: any
	if held <= 1 then
		-- the last use puts it away, and leaves any others of a mix ready (readiedAll drops the one with no uses)
		save.supplyReady = table.concat(SupplyRules.readiedAll(save), ",")
	end
	return true
end

-- Whether `save` can buy a pack of `item`, and the words when it cannot. `own`: a price of its own in place of the
-- pack's (the first Bubble Shampoo, firstPrice).
function SupplyRules.canBuy(
	save: Save,
	item: string,
	big: boolean?,
	own: number?
): (boolean, string?)
	local info = SupplyRules.info(item, big)
	if info == nil or info.pack == nil or info.price == nil then
		return false, "That is not for sale"
	end
	if SupplyRules.count(save.supplies, item) + info.pack > SupplyRules.MAX then
		return false, `You have plenty of {info.name}`
	end
	local price = own or info.price
	if save.coins < price then
		return false, `{info.name} costs {price} coins`
	end
	return true, nil
end

-- Buys a pack of `item`. Returns the coins spent, 0 when it could not.
function SupplyRules.buy(save: Save, item: string, big: boolean?, own: number?): number
	if not SupplyRules.canBuy(save, item, big, own) then
		return 0
	end
	local info = SupplyRules.info(item, big) :: Info
	local price, pack = own or info.price :: number, info.pack :: number
	save.coins -= price
	save.supplies[item] = SupplyRules.count(save.supplies, item) + pack
	return price
end

-- A reward of `uses` of `item`: the save takes what fits under MAX and the rest is paid as coins at the item's worth
-- a use. Returns the uses added and the coins paid for the rest. Nothing for a bad item or count.
function SupplyRules.give(save: Save, item: string, uses: number, big: boolean?): (number, number)
	if not SupplyRules.isItem(item) or type(uses) ~= "number" or uses ~= uses or uses < 1 then
		return 0, 0
	end
	local asked = math.min(math.floor(uses), SupplyRules.MAX)
	local held = SupplyRules.count(save.supplies, item)
	local added = math.min(asked, SupplyRules.MAX - held)
	local coins = (asked - added) * (SupplyRules.info(item, big) :: Info).worth
	if added > 0 then
		save.supplies[item] = held + added
	end
	if coins > 0 then
		save.coins += coins
	end
	return added, coins
end

-- Whether any use of `uses` (a Market kit's contents) fits under MAX.
function SupplyRules.fits(save: Save, uses: { { item: string, uses: number } }): boolean
	for _, entry in uses do
		if
			entry.uses > 0
			and SupplyRules.isItem(entry.item)
			and SupplyRules.count(save.supplies, entry.item) < SupplyRules.MAX
		then
			return true
		end
	end
	return false
end

-- (issue 4357) A kit bought for `price` coins: the save takes what fits under MAX. What does not fit is paid back at
-- its share of the price, not at its Shop worth: a kit is worth more than it costs, so its worth would pay a full
-- shelf more than the price. Returns the uses added and the coins paid back, never more than `price`.
function SupplyRules.giveBought(
	save: Save,
	uses: { { item: string, uses: number } },
	price: number,
	big: boolean?
): (number, number)
	local added, worth, over = 0, 0, 0
	for _, entry in uses do
		local info = SupplyRules.info(entry.item, big)
		if info == nil then
			continue
		end
		local held = SupplyRules.count(save.supplies, entry.item)
		local fit = math.clamp(SupplyRules.MAX - held, 0, entry.uses)
		if fit > 0 then
			save.supplies[entry.item] = held + fit
		end
		added += fit
		worth += entry.uses * info.worth
		over += (entry.uses - fit) * info.worth
	end
	local coins = if worth > 0 then math.min(over, math.floor(price * over / worth)) else 0
	save.coins += coins
	return added, coins
end

-- The coins `item` adds to a hand wash that pays `total` before it (Bubble Shampoo), 0 for any other item.
function SupplyRules.coinsExtra(total: number, item: string?): number
	if item ~= SupplyRules.SHAMPOO or total ~= total or total <= 0 then
		return 0
	end
	return math.floor(total * SupplyRules.COINS + 0.5)
end

-- The coins `item` adds to a bow that pays `bow` (Silk Ribbon pays it again), 0 for any other item or no bow.
function SupplyRules.bowExtra(bow: number, item: string?): number
	if item ~= SupplyRules.RIBBON or bow ~= bow or bow <= 0 then
		return 0
	end
	return math.floor(bow + 0.5)
end

-- How many times as quick the hand goes for the Player attribute SPEED_ATTRIBUTE's value: 1 for nothing or anything
-- that is not a share, never more than SPEED (the client trusts no more than this from an attribute).
function SupplyRules.hand(raw: unknown): number
	if type(raw) ~= "number" or raw ~= raw or raw <= 0 then
		return 1
	end
	return 1 + math.min(raw, SupplyRules.SPEED)
end

-- ATTRIBUTE's text for what a save holds, in ITEMS' order.
function SupplyRules.text(supplies: { [string]: number }): string
	local parts: { string } = {}
	for _, item in SupplyRules.ITEMS do
		local held = SupplyRules.count(supplies, item)
		if held > 0 then
			table.insert(parts, `{item}:{held}`)
		end
	end
	return table.concat(parts, ",")
end

-- The uses held by item from ATTRIBUTE's value; every item is there, 0 for one not held. Anything that is not such
-- a text gives all zeros.
function SupplyRules.held(value: unknown): { [string]: number }
	local out: { [string]: number } = {}
	for _, item in SupplyRules.ITEMS do
		out[item] = 0
	end
	if type(value) ~= "string" then
		return out
	end
	for item, uses in string.gmatch(value, "(%a+):(%d+)") do
		if out[item] ~= nil then
			out[item] = math.min(tonumber(uses) or 0, SupplyRules.MAX)
		end
	end
	return out
end

-- What a save's stored supplies are kept as: known items only, whole counts from 1 to MAX. With `keep` (switch
-- keepPaidItems, issue 2963) an item this server does not know (a newer publish's supply) keeps its stored count
-- beside them, untouched: every read here goes by a known item, so it is never shown or used, only not erased.
function SupplyRules.clean(raw: unknown, keep: boolean?): { [string]: number }
	local out: { [string]: number } = {}
	if type(raw) ~= "table" then
		return out
	end
	for _, item in SupplyRules.ITEMS do
		local held = SupplyRules.count(raw :: { [string]: number }, item)
		if held > 0 then
			out[item] = held
		end
	end
	if keep then
		SaveKeep.putBack(out, raw, function(item: string, held: unknown): boolean
			return item ~= "" and type(held) == "number" and not table.find(SupplyRules.ITEMS, item)
		end)
	end
	return out
end

return SupplyRules
