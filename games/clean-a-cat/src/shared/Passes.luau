--!strict
-- Passes: the game's five game passes (issue 518; tuning section 13). A game pass is a one time Robux purchase that
-- stays with the player for good. Each is listed by our own key with the pass id the owner gets when he creates it
-- on the group's game (Creator Hub > the game > Monetization > Passes). An id of 0 means "not created yet": its
-- button stays hidden and it can never be prompted. Prices are not here: the owner sets each on Roblox and
-- PassService reads it back (GetProductInfo) into the ReplicatedStorage attribute PRICE_PREFIX .. key, which the
-- buttons show before the confirm. Pass ids are public on Roblox, so they are fine in this repo.
--
-- The server keeps the Player attribute ATTRIBUTE_PREFIX .. key = true for each pass a player owns (PassService),
-- so the client can show what it changes (the Golden Sponge's gold bubbles, a second pet slot) and hide its button.
-- Shared, so a client can tell which buttons exist; only the server gives anything. Behind the LiveFlags switch
-- passes.
--
-- Each experience has its own passes (Derek, 2026-11-26, q2-wheremake), listed per experience as Products' are; IDS is
-- the set of the experience this runs in, and every id is 0 anywhere else.
--
-- The coin ladder (issue 1031, Derek 2026-11-27: "2x/3x coins ... make 3x appear when 2x is purchased"): 3x Coins
-- (TripleCoins) is offered only once 2x Coins is owned, with the switch coinLadder on (Passes.offered), and takes the
-- place of 2x on a hand wash (3 times, never 6). It always works once owned, switch or not.
--
-- 4x Coins (QuadCoins, issue 2368; docs/design/clean-a-cat/features/coin-ladder.md) is the next rung: offered only
-- once 3x Coins is owned, with the switch quadCoins on, and it pays 4 times in place of 3x (never 12). Like 3x it
-- always works once owned. Its id is 0 until the pass is made on that experience, so until then it has no card and the
-- server never prompts it.

local BuilderGoneRules = require(script.Parent:WaitForChild("BuilderGoneRules"))
local Products = require(script.Parent:WaitForChild("Products"))

local Passes = {}

Passes.FLAG = "passes"
Passes.PRICE_PREFIX = "PassPrice_"
Passes.ATTRIBUTE_PREFIX = "Pass_" -- Player attribute: true while the player owns that pass

-- What each pass does, in the tuning's words, for the shop card.
export type Info = {
	name: string,
	text: string,
}

-- key -> pass id, per experience; the shop's order is KEYS.
Passes.IDS_BY_GAME = table.freeze({
	[Products.DEV_GAME_ID] = table.freeze({
		DoubleCoins = 2098734880,
		TripleCoins = 2101069385, -- 3x Coins, made by store-setup 2026-11-27 (issue 1031)
		QuadCoins = 2114591305, -- 4x Coins, made by store-setup 2026-12-09 at 79 (issue 2368)
		SecondBuilder = 2098968783,
		GoldenSponge = 2102105899,
		Lou = 2100252843,
		SecondPetSlot = 2098518803,
	}),
	[Products.LIVE_GAME_ID] = table.freeze({
		DoubleCoins = 2114369198, -- made in Creator Hub 2026-12-08 at 10 Robux (issue 2357)
		-- the rest made by store-setup.yml on 2026-12-08 (issue 2381)
		TripleCoins = 2114677266,
		QuadCoins = 2113983699, -- 4x Coins, made by store-setup 2026-12-09 on Derek's word (issue 2368)
		SecondBuilder = 2115019247,
		GoldenSponge = 2112991239,
		Lou = 2114303280,
		SecondPetSlot = 2113317172,
	}),
}) :: { [number]: { [string]: number } }

-- Every key with id 0, with the design's price for each: the set for an experience not listed above.
Passes.NONE = table.freeze({
	DoubleCoins = 0, -- 2x Coins (SaleRules.REGULAR_PASSES)
	TripleCoins = 0, -- 3x Coins, offered once 2x is owned
	QuadCoins = 0, -- 4x Coins, offered once 3x is owned (quadCoins)
	SecondBuilder = 0, -- Second Builder (299)
	GoldenSponge = 0, -- Golden Sponge (99)
	Lou = 0, -- Extra Worker, Lou the third helper (299)
	SecondPetSlot = 0, -- Second pet slot (199)
}) :: { [string]: number }

-- key -> pass id in the experience this runs in.
Passes.IDS = Products.pick(Passes.IDS_BY_GAME, Products.currentGame(), Passes.NONE)

-- key -> pass id whose price is read, for showing it only (Products.priceSet, issue 1147).
Passes.PRICE_IDS =
	Products.priceSet(Passes.IDS_BY_GAME, Products.currentGame(), Products.inStudio(), Passes.NONE)

Passes.KEYS = table.freeze({
	"DoubleCoins",
	"TripleCoins",
	"QuadCoins",
	"SecondBuilder",
	"GoldenSponge",
	"Lou",
	"SecondPetSlot",
}) :: { string }

Passes.INFO = table.freeze({
	DoubleCoins = table.freeze({
		name = "2x Coins",
		text = "Every cat you wash by hand pays double",
	}) :: Info,
	TripleCoins = table.freeze({
		name = "3x Coins",
		text = "Every cat you wash by hand pays triple, in place of double",
	}) :: Info,
	QuadCoins = table.freeze({
		name = "4x Coins",
		text = "Every cat you wash by hand pays 4 times, in place of triple",
	}) :: Info,
	SecondBuilder = table.freeze({
		name = "Second Builder",
		text = "Build a tub or station and a room at the same time",
	}) :: Info,
	GoldenSponge = table.freeze({
		name = "Golden Sponge",
		text = "The best sponge with gold bubbles, and +20% on every cat you wash by hand",
	}) :: Info,
	-- the pass is "Extra Worker", never the helper's own name (Derek, 2026-11-27); the key stays Lou in saves and code
	Lou = table.freeze({ name = "Extra Worker", text = "A third helper, with his own wash stand" }) :: Info,
	SecondPetSlot = table.freeze({
		name = "2nd pet slot", -- short enough for the small phone Shop card (issue 838)
		text = "A second pet for you and every helper",
	}) :: Info,
}) :: { [string]: Info }

-- Hand wash pay (tuning worker.doubleCoins: hand washes only, never a worker's pay or the tip jar).
Passes.DOUBLE_TIMES = 2
Passes.TRIPLE_TIMES = 3 -- 3x Coins, in place of DOUBLE_TIMES (never both)
Passes.QUAD_TIMES = 4 -- 4x Coins, in place of TRIPLE_TIMES (the highest owned pays, never a product)
Passes.LADDER_FLAG = "coinLadder"
Passes.QUAD_FLAG = "quadCoins" -- 4x Coins is offered (issue 2368)
Passes.SPONGE_TIMES = 1.2
-- Switch spongeBig (issue 1938, Derek 2026-12-06: "make the golden sponge pass much better should be +200% coins for
-- every cat you wash by hand to entice people who actually play the game and wash to buy it over buying 2x coins";
-- Design-Agent's numbers on the issue). With it on the Golden Sponge adds 200% of a hand wash's coins, and the pay
-- passes' shares ADD, never multiply: the sponge alone pays 3 times, with 2x Coins 4 times, with 3x Coins 5 times
-- (multiplied they would be 6 and 9 times, which breaks the coin prices of every late build). Helpers get no sponge.
Passes.SPONGE_BIG_FLAG = "spongeBig"
Passes.SPONGE_BIG = 2 -- the share of a hand wash's coins the sponge adds: +200%
Passes.SPONGE_SAYS = "+20%" -- what the cards say of the sponge today
Passes.SPONGE_BIG_SAYS = "+200%" -- and with the switch on

-- Switch coinsAll (issue 1938, Derek 2026-12-06 wants the Golden Sponge to be the pass for players who wash and 2x
-- Coins the pass for everything; Design-Agent's point 3 on the issue). With it on 2x Coins and 3x Coins also cover the
-- helpers' washes: a helper's pay is doubled, or tripled. Never the tip jar, which has its own boosts, and never the
-- Golden Sponge, which stays a hand wash pass. The cards say "every cat" where they said "by hand" (ALL_WORDS).
Passes.ALL_FLAG = "coinsAll"
Passes.ALL_WORDS = table.freeze({
	["Every cat you wash by hand pays double"] = "Every cat washed in your spa pays double",
	["Every cat you wash by hand pays triple, in place of double"] = "Every cat washed in your spa pays triple, in place of double",
	["Every cat you wash by hand pays 4 times, in place of triple"] = "Every cat washed in your spa pays 4 times, in place of triple",
	["Double coins on cats you wash by hand"] = "Double coins on every cat in your spa",
	["Triple coins on hand washes, in place of 2x"] = "Triple coins on every cat, in place of 2x",
	["4x coins on hand washes, in place of 3x"] = "4x coins on every cat, in place of 3x",
}) :: { [string]: string }

-- A card's words about 2x or 3x Coins as the switch has them (`isOn` is LiveFlags.isOn; nil is off). Any other words
-- come back unchanged.
function Passes.coinsText(text: string, isOn: ((flag: string) -> boolean)?): string
	if isOn == nil or not isOn(Passes.ALL_FLAG) then
		return text
	end
	return Passes.ALL_WORDS[text] or text
end

-- How many times a wash pays with the coin passes a player owns: the highest rung owned (4x, else 3x, else 2x), 1
-- with none. The rungs never multiply each other (issue 2368: 4x pays 4 times, never 4 x 3 x 2).
function Passes.coinTimes(owns: (key: string) -> boolean): number
	if owns("QuadCoins") then
		return Passes.QUAD_TIMES
	elseif owns("TripleCoins") then
		return Passes.TRIPLE_TIMES
	elseif owns("DoubleCoins") then
		return Passes.DOUBLE_TIMES
	end
	return 1
end

-- (coinsAll) The extra coins 2x or 3x Coins add to a helper's wash that paid `coins`: as much again, or twice as much
-- again with 3x (three times as much again with 4x). 0 with no coin pass or with the switch off (`all` false).
function Passes.helperExtra(coins: number, owns: (key: string) -> boolean, all: boolean?): number
	if not all or coins ~= coins or coins <= 0 then
		return 0
	end
	return math.floor(coins * (Passes.coinTimes(owns) - 1) + 0.5)
end

-- The pass id for `key`, or nil while it is not created (0) or unknown.
function Passes.id(key: string): number?
	local id = Passes.IDS[key]
	return if type(id) == "number" and id > 0 then id else nil
end

-- The pass id whose price shows for `key`, or nil. Never use it to sell or to check ownership: that is Passes.id.
function Passes.priceId(key: string): number?
	local id = Passes.PRICE_IDS[key]
	return if type(id) == "number" and id > 0 then id else nil
end

-- Our key for a pass id, or nil.
function Passes.keyOf(id: number): string?
	if id <= 0 then
		return nil
	end
	for key, value in Passes.IDS do
		if value == id then
			return key
		end
	end
	return nil
end

-- Whether the shop offers pass `key` now; PassService.onRequest refuses any pass this says no to. The coin ladder
-- shows one rung: 2x Coins until 3x is offered; 3x Coins only while coinLadder is on and 2x is owned (or 3x is owned
-- already, so its card says Owned), and then in 2x's place, as it pays in its place; 4x Coins only while quadCoins is
-- on and 3x is owned (or 4x is owned already), and then in 3x's place. (builderGone, issue 4735) The Second Builder
-- never, also not as an owned card. Every other pass always.
function Passes.offered(
	key: string,
	owns: (key: string) -> boolean,
	isOn: (flag: string) -> boolean
): boolean
	if BuilderGoneRules.gone(key, isOn) then
		return false
	end
	local quad = owns("QuadCoins") or (isOn(Passes.QUAD_FLAG) and owns("TripleCoins"))
	local triple = not quad
		and (owns("TripleCoins") or (isOn(Passes.LADDER_FLAG) and owns("DoubleCoins")))
	if key == "QuadCoins" then
		return quad
	elseif key == "TripleCoins" then
		return triple
	elseif key == "DoubleCoins" then
		return not quad and not triple
	end
	return true
end

-- Switch coinSideBySide (issue 2181, Derek 2026-12-08: "how the look should be for the 2x versus 3x money, just so
-- people don't buy 3x without having 2x first"; needs coinLadder). The shop shows 2x and 3x Coins side by side: until
-- 2x is owned the 3x card is greyed and says it needs 2x in pictures (a lock and the 2x picture), with no Buy button.
-- Only the look changes: Passes.offered, which the server (PassService.onRequest) uses, still refuses 3x without 2x.
Passes.SIDE_FLAG = "coinSideBySide"

-- Switch tripleWait (issue 4301, Derek 2026-12-24: "don't even show 3x money in passes until 2x is boguht"): no greyed
-- card. With it on 3x Coins has no card at all until 2x is owned, then it shows beside the owned 2x card at once.
Passes.WAIT_FLAG = "tripleWait"

-- Whether the shop draws a card for pass `key`. Without coinSideBySide this is Passes.offered; with it (and the
-- ladder on) both rungs show, except 2x once 3x is owned, as 3x pays in its place. 4x Coins is never greyed: it shows
-- as Passes.offered says, and once it shows it takes the place of both.
function Passes.shown(
	key: string,
	owns: (key: string) -> boolean,
	isOn: (flag: string) -> boolean
): boolean
	if BuilderGoneRules.gone(key, isOn) then
		return false
	end
	if key ~= "QuadCoins" and isOn(Passes.SIDE_FLAG) and isOn(Passes.LADDER_FLAG) then
		if Passes.offered("QuadCoins", owns, isOn) then
			return key ~= "DoubleCoins" and key ~= "TripleCoins"
		elseif key == "DoubleCoins" then
			return not owns("TripleCoins")
		elseif key == "TripleCoins" and isOn(Passes.WAIT_FLAG) then
			return Passes.offered(key, owns, isOn)
		end
		return true
	end
	return Passes.offered(key, owns, isOn)
end

-- Whether `key`'s card is greyed: 3x Coins shown before 2x is owned (coinSideBySide). Never a card the server accepts.
function Passes.locked(
	key: string,
	owns: (key: string) -> boolean,
	isOn: (flag: string) -> boolean
): boolean
	return key == "TripleCoins"
		and not owns("TripleCoins")
		and not owns("DoubleCoins")
		and Passes.shown(key, owns, isOn)
		and not Passes.offered(key, owns, isOn)
end

-- The most cards the shop shows at once: every pass but one rung of the three step coin ladder (six with
-- coinSideBySide).
Passes.SHOP_CARDS = 5

-- The extra coins the pay passes add to a hand wash that paid `coins`: 2x Coins doubles it (3x Coins triples it in
-- its place, 4x Coins pays 4 times in the place of both) and the Golden Sponge adds 20%, one on top of the other (2x
-- and the sponge give 2.4 times, 3x and the sponge 3.6, 4x and the sponge 4.8). 0 with none. `big` (switch
-- spongeBig): the sponge adds SPONGE_BIG and the shares add (4x and the sponge 6 times).
function Passes.handExtra(coins: number, owns: (key: string) -> boolean, big: boolean?): number
	if big then
		local share = Passes.coinTimes(owns) - 1
		if owns("GoldenSponge") then
			share += Passes.SPONGE_BIG
		end
		return math.max(0, math.floor(coins * share + 0.5))
	end
	local times = Passes.coinTimes(owns)
	if owns("GoldenSponge") then
		times *= Passes.SPONGE_TIMES
	end
	return math.max(0, math.floor(coins * times + 0.5) - coins)
end

-- A card's words about the Golden Sponge, with its number as the switch has it: "+20%" reads "+200%" with spongeBig
-- on (`isOn` is LiveFlags.isOn; nil is off). Any other words come back unchanged.
function Passes.spongeText(text: string, isOn: ((flag: string) -> boolean)?): string
	if isOn == nil or not isOn(Passes.SPONGE_BIG_FLAG) then
		return text
	end
	local from = string.gsub(Passes.SPONGE_SAYS, "%p", "%%%0")
	local to = string.gsub(Passes.SPONGE_BIG_SAYS, "%%", "%%%%")
	return (string.gsub(text, from, to))
end

-- Every recap line handLine can give, for the client's check of a recap.
Passes.LINES = table.freeze({
	"4x Coins and Golden Sponge",
	"4x Coins",
	"3x Coins and Golden Sponge",
	"3x Coins",
	"2x Coins and Golden Sponge",
	"2x Coins",
	"Golden Sponge",
}) :: { string }

-- The recap line's words for the pay passes a player owns, or nil with neither.
function Passes.handLine(owns: (key: string) -> boolean): string?
	local triple, double, sponge = owns("TripleCoins"), owns("DoubleCoins"), owns("GoldenSponge")
	if owns("QuadCoins") then
		return if sponge then "4x Coins and Golden Sponge" else "4x Coins"
	elseif triple then
		return if sponge then "3x Coins and Golden Sponge" else "3x Coins"
	elseif double and sponge then
		return "2x Coins and Golden Sponge"
	elseif double then
		return "2x Coins"
	elseif sponge then
		return "Golden Sponge"
	end
	return nil
end

return table.freeze(Passes)
