--!strict
-- Products: the game's developer products (one time Robux buys a player can make again) by our own key, with the
-- product id the owner gets when he creates each one on the group's game (Creator Hub > the game > Monetization >
-- Developer Products). An id of 0 means "not created yet": whatever sells it stays hidden, so nothing can be bought
-- before the owner has made it. Prices are not here: each product's price is set by the owner on Roblox, and
-- PurchaseService reads it back (GetProductInfo) into the ReplicatedStorage attribute PRICE_PREFIX .. key, which
-- the buttons show. Product ids are public on Roblox, so they are fine in this repo.
--
-- Shared, so a client can tell which buttons exist; only the server (PurchaseService) grants anything.
--
-- Each experience has its own products (Derek, 2026-11-26): the dev set was made with the group key by the
-- store-setup workflow on 2026-11-26 (issue 850) and the live set is made the same way on promotion day.
-- Was (q2-wheremake): he makes the dev set now and the live set
-- when he promotes, so the ids are listed per experience (game.GameId) and IDS is the set of the experience this runs
-- in. Anywhere else (a place file opened on its own in Studio, GameId 0) every id is 0, so nothing sells.

local Products = {}

Products.PRICE_PREFIX = "ProductPrice_"

Products.DEV_GAME_ID = 10778775478 -- Clean-a-Cat-Dev
Products.LIVE_GAME_ID = 10778773655 -- Clean a Cat

-- The experience this runs in (game.GameId), 0 when it cannot be read.
function Products.currentGame(): number
	local ok, id = pcall(function()
		return game.GameId
	end)
	return if ok and type(id) == "number" then id else 0
end

-- The set of ids of experience `gameId` in `byGame`, or `none` (every id 0) for any other experience.
function Products.pick(
	byGame: { [number]: { [string]: number } },
	gameId: number,
	none: { [string]: number }
): { [string]: number }
	local set: { [string]: number }? = byGame[gameId]
	return set or none
end

-- Whether this runs in Roblox Studio, false when it cannot be read.
function Products.inStudio(): boolean
	local ok, studio = pcall(function()
		return game:GetService("RunService"):IsStudio()
	end)
	return ok and studio == true
end

-- The ids whose prices are read for the buttons (issue 1147). Inside an experience that is its own set. In a place
-- file opened on its own in Studio (GameId 0) it is the dev set, so Derek's local test copy shows real prices, while
-- IDS there stays every id 0 and nothing can be bought. Anywhere else it is `none`.
function Products.priceSet(
	byGame: { [number]: { [string]: number } },
	gameId: number,
	studio: boolean,
	none: { [string]: number }
): { [string]: number }
	local set: { [string]: number }? = byGame[gameId]
	if set then
		return set
	end
	local dev: { [string]: number }? = byGame[Products.DEV_GAME_ID]
	if gameId == 0 and studio and dev then
		return dev
	end
	return none
end

-- key -> product id, per experience. Finish now tiers (FinishRules.TIERS, issue 515).
Products.IDS_BY_GAME = table.freeze({
	[Products.DEV_GAME_ID] = table.freeze({
		FinishTier1 = 3736696217,
		FinishTier2 = 3736696230,
		FinishTier3 = 3736696237,
		FinishTier4 = 3736696245,
		FinishTier5 = 3736696252,
		CrateOne = 3736696263,
		CrateFive = 3736696269,
		StarterPack = 3736696279,
		CatPass1 = 3741400661, -- made by store-setup.yml on 2026-12-08 (issue 1918)
		CatPass2 = 3754430926, -- (issue 4769) made by store-setup.yml on 2026-12-28; sold only while season 2 runs
		GachaOne = 0, -- (issue 2194) not made yet
		GachaFive = 0,
		GachaTen = 0,
		ThankYou = 3741838728, -- made by store-setup.yml on 2026-12-09 (issue 2359)
		StylishPack = 3742212147, -- (issue 2361) looks packs, made by store-setup.yml on 2026-12-10
		RoyalPack = 3742212155,
		AdventurePack = 3744656740, -- (issue 2995) accessory packs, made by store-setup.yml on 2026-12-13
		DreamyPack = 3744656754,
	}),
	[Products.LIVE_GAME_ID] = table.freeze({
		-- made by store-setup.yml on 2026-12-08 (issue 2381); the snow globe rolls wait until dev has them
		FinishTier1 = 3741798886,
		FinishTier2 = 3741798895,
		FinishTier3 = 3741798904,
		FinishTier4 = 3741798910,
		FinishTier5 = 3741798921,
		CrateOne = 3741798926,
		CrateFive = 3741798937,
		StarterPack = 3741798943,
		CatPass1 = 3741798952,
		CatPass2 = 3754431730, -- (issue 4769) made by store-setup.yml on 2026-12-28 on Derek's word
		GachaOne = 0,
		GachaFive = 0,
		GachaTen = 0,
		ThankYou = 3742104542, -- made by store-setup.yml on 2026-12-09 on Derek's word (issue 2359)
		StylishPack = 3742212650, -- (issue 2361) made by store-setup.yml on 2026-12-10 on Derek's word
		RoyalPack = 3742212659,
		AdventurePack = 3750228235, -- (issue 3998) made by store-setup.yml on 2026-12-22 on Derek's word
		DreamyPack = 3750228250,
	}),
}) :: { [number]: { [string]: number } }

-- Every key with id 0, with the design's price for each: the set for an experience not listed above.
Products.NONE = table.freeze({
	FinishTier1 = 0, -- Finish now, 5 minutes or less left (design: 5 Robux)
	FinishTier2 = 0, -- 30 minutes or less (15)
	FinishTier3 = 0, -- 2 hours or less (35)
	FinishTier4 = 0, -- 8 hours or less (75)
	FinishTier5 = 0, -- more than 8 hours (99)
	CrateOne = 0, -- one normal crate (CrateRules.SHOP, issue 514; 49 Robux): a paid random item, odds shown first
	CrateFive = 0, -- five normal crates (199)
	StarterPack = 0, -- the starter pack: Golden Sponge, Second pet slot and 2x Coins (StarterRules, issue 519; 199, Derek 2026-11-26)
	CatPass1 = 0, -- the CatPass paid track, season 1 (CatPassRules, issue 1883; 199, Derek 2026-12-06; issue 1918)
	CatPass2 = 0, -- season 2's (issue 4769; 199)
	GachaOne = 0, -- one snow globe roll (EventGachaRules, issue 2194; 49): a paid random item, odds shown first
	GachaFive = 0, -- five rolls (229)
	GachaTen = 0, -- ten rolls (449)
	ThankYou = 0, -- the Thank You item (ThankYouRules, issue 2359; 25, 12 on the launch sale): can be bought again
	StylishPack = 0, -- the Stylish looks pack (LooksPackRules, issue 2361; 199, never on sale): looks only, once
	RoyalPack = 0, -- the Royal looks pack (199, never on sale)
	AdventurePack = 0, -- (accessoryPacks, issue 2995) the Adventure accessory pack (199, never on sale): looks only, once
	DreamyPack = 0, -- the Dreamy accessory pack (199, never on sale)
}) :: { [string]: number }

-- key -> product id in the experience this runs in.
Products.IDS = Products.pick(Products.IDS_BY_GAME, Products.currentGame(), Products.NONE)

-- key -> product id whose price is read (only for showing it; see priceSet).
Products.PRICE_IDS = Products.priceSet(
	Products.IDS_BY_GAME,
	Products.currentGame(),
	Products.inStudio(),
	Products.NONE
)

-- The product id for `key`, or nil while it is not created (0) or unknown.
function Products.id(key: string): number?
	local id = Products.IDS[key]
	return if type(id) == "number" and id > 0 then id else nil
end

-- The product id whose price shows for `key`, or nil. Never use it to sell: that is Products.id.
function Products.priceId(key: string): number?
	local id = Products.PRICE_IDS[key]
	return if type(id) == "number" and id > 0 then id else nil
end

-- Our key for a product id, or nil.
function Products.keyOf(id: number): string?
	if id <= 0 then
		return nil
	end
	for key, value in Products.IDS do
		if value == id then
			return key
		end
	end
	return nil
end

return table.freeze(Products)
