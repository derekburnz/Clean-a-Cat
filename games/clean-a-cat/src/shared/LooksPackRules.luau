--!strict
-- LooksPackRules: the looks packs (issue 2361, docs/design/clean-a-cat/features/looks-packs.md; monetization deep dive
-- pick 7, Derek 2026-12-09: "start it now and release it"). Behind the switch looksPacks, off by default.
--
-- A pack is a developer product bought once for Robux. It holds two pet outfits and one spa look, worn in the same two
-- slots as the CatPass and Winter Bells looks (PassWearRules.PACK). Looks only: nothing in a pack pays coins, adds
-- luck, speeds anything up or counts toward the collection bonus (paid cosmetics give no luck, Derek 2026-12-08).
-- Nothing is random, so there are no odds; every item shows on the card before the buy.
--
-- A developer product and not a game pass on purpose: Every Pass promises "every game pass ... and every new pass", and
-- a pack is not part of that promise. The save keeps what was bought (save.packs, a list of pack keys), written with
-- the receipt in PurchaseService, so a pack is kept for good and is never sold twice to one player.
--
-- The switch opens the sale only: a pack already bought stays wearable with the switch off (it was paid for).
-- Pure, so tests/specs/LooksPackRules.spec.luau covers it; LooksPackService runs it.
-- (accessoryPacks, issue 2995) Two more packs of pet accessories (PassWearRules face and back slots, and chest pieces in
-- the outfit slot): the Adventure Pack and the Dreamy Pack, three accessories each and no spa look. A pack with its own
-- `flag` is sold only while that switch is on too (`selling`), so it waits for its product and its card picture.
local SaveKeep = require(script.Parent:WaitForChild("SaveKeep"))

local LooksPackRules = {}

LooksPackRules.FLAG = "looksPacks"
LooksPackRules.REMOTE = "RequestLooksPack" -- client to server: a pack key; the server opens Roblox's prompt
LooksPackRules.REQUEST_PER_SECOND = 0.5
LooksPackRules.PROMPT_SECONDS = 2 -- the least gap between two prompts for one player: the packs stand side by side (issue
-- 4752), so a prompt closed on one and a click on the next within 5 seconds did nothing
LooksPackRules.ATTRIBUTE_PREFIX = "LooksPack_" -- Player attribute: true for each pack the player owns
LooksPackRules.TAB = "Packs" -- the Shop tab (StoreTabRules)

export type Pack = {
	key: string, -- the Products key, the save's word and the Shop card's key
	name: string,
	line: string, -- the card's one short line: what is in it
	icon: string, -- the card's picture (Icons): CleanACat_UI_Shop_Pack<...>
	outfits: { string }, -- PassWearRules outfit ids
	themes: { string }, -- PassWearRules theme ids
	faces: { string }, -- (accessoryPacks) PassWearRules face ids
	backs: { string }, -- and back ids
	flag: string?, -- (accessoryPacks) a switch the pack's sale also needs
}

local function pack(
	key: string,
	name: string,
	line: string,
	icon: string,
	outfits: { string },
	themes: { string },
	faces: { string }?,
	backs: { string }?,
	flag: string?
): Pack
	return table.freeze({
		key = key,
		name = name,
		line = line,
		icon = icon,
		outfits = table.freeze(outfits),
		themes = table.freeze(themes),
		faces = table.freeze(faces or {} :: { string }),
		backs = table.freeze(backs or {} :: { string }),
		flag = flag,
	}) :: Pack
end

LooksPackRules.ACCESSORY_FLAG = "accessoryPacks"
-- (issue 3045) The switch that shows face and back pieces on pets and lists them in Looks (PassWearRules.ACCESSORY_FLAG).
-- An accessory pack is sold only while it is on too: with it off two of a pack's three pieces could not be seen or worn.
LooksPackRules.ACCESSORY_SHOWN_FLAG = "petAccessories"

-- The packs, in the Shop's order. Prices are Roblox's (SaleRules.REGULAR_PRODUCTS): every pack is 199 (Derek 2026-12-22, issue 3998).
LooksPackRules.PACKS = table.freeze({
	pack("StylishPack", "Stylish Pack", "Cool cap, gold chain, disco spa", "ShopPackStylish", {
		"CoolCap",
		"GoldChain",
	}, { "Disco" }),
	pack("RoyalPack", "Royal Pack", "Tiara, pearl collar, royal spa", "ShopPackRoyal", {
		"Tiara",
		"PearlCollar",
	}, { "Royal" }),
	-- (accessoryPacks) the two accessory packs
	-- (issue 3045) their lines are short on purpose: a longer one was cut off with "..." on every tablet, desktop
	-- and console (UI gate scene ShopPacksFour); keep a new pack's line to about 28 letters
	pack(
		"AdventurePack",
		"Adventure Pack",
		"Backpack, bandana, glasses",
		"ShopPackAdventure",
		{ "Bandana" },
		{},
		{ "RoundSpecs" },
		{ "ExplorerPack" },
		LooksPackRules.ACCESSORY_FLAG
	),
	pack(
		"DreamyPack",
		"Dreamy Pack",
		"Wings, shades, bell collar",
		"ShopPackDreamy",
		{ "BellCollar" },
		{},
		{ "HeartShades" },
		{ "FairyWings" },
		LooksPackRules.ACCESSORY_FLAG
	),
}) :: { Pack }

LooksPackRules.KEYS = table.freeze((function()
	local out: { string } = {}
	for _, entry in LooksPackRules.PACKS do
		table.insert(out, entry.key)
	end
	return out
end)()) :: { string }

-- The pack with key `key`, or nil.
function LooksPackRules.packOf(key: unknown): Pack?
	if type(key) ~= "string" then
		return nil
	end
	for _, entry in LooksPackRules.PACKS do
		if entry.key == key then
			return entry
		end
	end
	return nil
end

-- The save's `packs` field, read safely: known pack keys only, each once, in the Shop's order.
function LooksPackRules.clean(raw: unknown): { string }
	local out: { string } = {}
	if type(raw) ~= "table" then
		return out
	end
	local list = raw :: { [any]: unknown }
	for _, key in LooksPackRules.KEYS do
		if table.find(list :: any, key) then
			table.insert(out, key)
		end
	end
	return out
end

-- Whether the save's `packs` holds `key`.
function LooksPackRules.owns(raw: unknown, key: string): boolean
	return table.find(LooksPackRules.clean(raw), key) ~= nil
end

-- The save's `packs` with `key` added (a new list), and whether it was new. With `keep` (switch keepPaidItems,
-- issue 2963) the list written back also keeps the pack keys this server does not know, at the end: a pack sold by a
-- newer publish stays in the save when an older server grants another pack. Without it they are dropped.
function LooksPackRules.add(raw: unknown, key: string, keep: boolean?): ({ string }, boolean)
	local owned = LooksPackRules.clean(raw)
	local isNew = LooksPackRules.packOf(key) ~= nil and not table.find(owned, key)
	if isNew then
		table.insert(owned, key)
		owned = LooksPackRules.clean(owned)
	end
	if keep then
		owned = SaveKeep.keepIds(owned, raw, function(id: string): boolean
			return LooksPackRules.packOf(id) ~= nil
		end)
	end
	return owned, isNew
end

-- A pack's looks by PassWearRules kind (outfit, theme, face, back).
function LooksPackRules.looksOf(entry: Pack): { [string]: { string } }
	return { outfit = entry.outfits, theme = entry.themes, face = entry.faces, back = entry.backs }
end

-- The look ids the packs in `owned` (a cleaned list) give, by kind.
function LooksPackRules.items(owned: { string }): {
	outfit: { string },
	theme: { string },
	face: { string },
	back: { string },
}
	local out = {
		outfit = {} :: { string },
		theme = {} :: { string },
		face = {} :: { string },
		back = {} :: { string },
	}
	for _, key in owned do
		local entry = LooksPackRules.packOf(key)
		if entry then
			for kind, list in LooksPackRules.looksOf(entry) do
				for _, id in list do
					table.insert((out :: any)[kind], id)
				end
			end
		end
	end
	return out
end

-- The pack a look id comes in, or nil.
function LooksPackRules.packFor(id: string): string?
	for _, entry in LooksPackRules.PACKS do
		for _, list in LooksPackRules.looksOf(entry) do
			if table.find(list, id) then
				return entry.key
			end
		end
	end
	return nil
end

-- (accessoryPacks) Whether pack `key` is on sale: the looksPacks switch on and, for a pack with its own flag, that one
-- too. `isOn` reads a switch (LiveFlags.isOn).
-- (issue 3045) A pack with face or back pieces also needs petAccessories on, so nobody pays for pieces the game does
-- not show yet.
function LooksPackRules.selling(key: string, isOn: (string) -> boolean): boolean
	local entry = LooksPackRules.packOf(key)
	if entry == nil or not isOn(LooksPackRules.FLAG) then
		return false
	end
	if (#entry.faces > 0 or #entry.backs > 0) and not isOn(LooksPackRules.ACCESSORY_SHOWN_FLAG) then
		return false
	end
	return entry.flag == nil or isOn(entry.flag :: string)
end

-- Whether the server may open a prompt for `key`: the switch on, a known pack the save does not hold, and no prompt
-- for this player in the last PROMPT_SECONDS (`last` is the os.clock of their last prompt, `clock` now).
function LooksPackRules.mayPrompt(
	on: boolean,
	key: unknown,
	raw: unknown,
	last: number?,
	clock: number
): boolean
	if not on or type(key) ~= "string" or LooksPackRules.packOf(key) == nil then
		return false
	end
	if LooksPackRules.owns(raw, key :: string) then
		return false
	end
	return last == nil or clock - last >= LooksPackRules.PROMPT_SECONDS
end

return table.freeze(LooksPackRules)
