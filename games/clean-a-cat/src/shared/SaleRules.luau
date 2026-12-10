--!strict
-- SaleRules: the launch sale (issue 1032, Derek's playtest of 2026-11-27: "put everything on 50% off and throw the
-- classic redline cut through old pricing with the new pricing"). Behind the switch launchSale, off by default.
--
-- Honest by how it is built (rule 10, monetization-policy): Roblox charges the price it holds, and that is the price
-- a card shows (the PRICE attributes PassService and the product services read from Roblox). The struck price is the
-- REGULAR one below, the price the item goes back to when the sale ends, and it shows only while the switch is on and
-- the live price really is lower. Prices on Roblox are changed by store-setup (action sale-prices sets salePrice of
-- each REGULAR price, regular-prices sets them back), dev first, live only on Derek's word. No timer, no "hurry".
--
-- REGULAR here and the prices in tools/opencloud/store-setup.py are the same list; change both together.
-- Pure, so tests/specs/SaleRules.spec.luau covers it.
local SaleRules = {}

SaleRules.FLAG = "launchSale"
SaleRules.LABEL = "Launch sale: 50% off"

-- Robux, by Passes key: 2x then 3x Coins is the cheap ladder (issue 2357, Derek 2026-12-08: 2x Coins "at least 10
-- robux"; 3x 39, 19 on the sale; 4x Coins 79, 39 on the sale, offered with its own switch quadCoins, issue 2368;
-- docs/design/clean-a-cat/features/coin-ladder.md).
SaleRules.REGULAR_PASSES = table.freeze({
	DoubleCoins = 10,
	TripleCoins = 39,
	QuadCoins = 79,
	SecondBuilder = 299,
	GoldenSponge = 99,
	Lou = 249,
	SecondPetSlot = 249,
}) :: { [string]: number }

-- Robux, by Products key.
SaleRules.REGULAR_PRODUCTS = table.freeze({
	FinishTier1 = 5,
	FinishTier2 = 15,
	FinishTier3 = 35,
	FinishTier4 = 75,
	FinishTier5 = 99,
	CrateOne = 49,
	CrateFive = 199,
	StarterPack = 199,
	CatPass1 = 199, -- the CatPass paid track, season 1 (Derek, 2026-12-06; issue 1883)
	GachaOne = 49, -- (issue 2194) snow globe rolls x1, x5 and x10, event-gacha spec; Derek may change them
	GachaFive = 229,
	GachaTen = 449,
	ThankYou = 25, -- the Thank You item (issue 2359, monetization-deep-dive pick 3): 12 on the sale (half, rounded down)
	StylishPack = 399, -- (issue 2361) the looks packs, never on the sale (NO_SALE)
	RoyalPack = 599,
}) :: { [string]: number }

-- Keys the launch sale never cuts: 2x Coins is already the cheap first buy and stays at 10 (issue 2357, Derek
-- 2026-12-08: no 5 Robux sale). store-setup.py's NO_SALE is the same list.
-- Every Pass (AllPasses, issue 2481) is never on the sale: its saving is the deal (AllPassesRules).
-- The looks packs (issue 2361) are never on the sale: a top shelf item at one honest price, no struck number.
SaleRules.NO_SALE = table.freeze({
	DoubleCoins = true,
	AllPasses = true,
	StylishPack = true,
	RoyalPack = true,
}) :: { [string]: boolean }

-- The sale price of a regular price: half, rounded down, at least 1 Robux.
function SaleRules.salePrice(regular: number): number
	return math.max(1, regular // 2)
end

-- The sale price of `key`: its regular price for a NO_SALE key, else salePrice.
function SaleRules.salePriceOf(key: string, regular: number): number
	return if SaleRules.NO_SALE[key] then regular else SaleRules.salePrice(regular)
end

-- The struck price to show beside `live` (the price Roblox charges), or nil: only with the sale on, a regular price
-- known for `key` and `live` really below it.
function SaleRules.was(
	regular: { [string]: number },
	key: string,
	live: number?,
	isOn: (flag: string) -> boolean
): number?
	local full = regular[key]
	if not isOn(SaleRules.FLAG) or full == nil or live == nil or live >= full then
		return nil
	end
	return full
end

return table.freeze(SaleRules)
