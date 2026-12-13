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
SaleRules.LABEL = "Launch sale"

-- Robux, by Passes key. Clean amounts (issue 2689, Derek 2026-12-10: "make golden sponge like 99 robux and 2/3/4x like
-- 25, 50, 100", "make the other passes better clean amounts like 99 or 199 or 499"). 2x then 3x then 4x Coins is the
-- ladder (issues 2357, 2368; docs/design/clean-a-cat/features/coin-ladder.md).
SaleRules.REGULAR_PASSES = table.freeze({
	DoubleCoins = 25,
	TripleCoins = 50,
	QuadCoins = 100,
	SecondBuilder = 299,
	GoldenSponge = 99,
	Lou = 299,
	SecondPetSlot = 199,
}) :: { [string]: number }

-- Sale prices Derek picked by hand (issue 2689: "can make it on sale like 5,20,50 for now", "and 25 for sponge"); any
-- other key on the sale is half its regular price (salePrice). store-setup.py's SALE_PRICE is the same list.
-- Second Builder and Extra Worker 99 (issue 2849, Derek 2026-12-10: "lower the 149 passes to 99").
SaleRules.SALE_PASSES = table.freeze({
	DoubleCoins = 5,
	TripleCoins = 20,
	QuadCoins = 50,
	GoldenSponge = 25,
	SecondBuilder = 99,
	Lou = 99,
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
	AdventurePack = 399, -- (accessoryPacks, issue 2995) the accessory packs, never on the sale either
	DreamyPack = 599,
}) :: { [string]: number }

-- Keys the launch sale never cuts: Every Pass (AllPasses, issue 2481), whose saving is the deal (AllPassesRules).
-- store-setup.py's NO_SALE is the same list. (2x Coins was here at 10 until issue 2689 made it 25, 5 on the sale.)
-- The looks packs (issue 2361) are never on the sale: a top shelf item at one honest price, no struck number.
SaleRules.NO_SALE = table.freeze({
	AllPasses = true,
	StylishPack = true,
	RoyalPack = true,
	AdventurePack = true,
	DreamyPack = true,
}) :: { [string]: boolean }

-- The sale price of a regular price: half, rounded down, at least 1 Robux.
function SaleRules.salePrice(regular: number): number
	return math.max(1, regular // 2)
end

-- The sale price of `key`: its regular price for a NO_SALE key, Derek's price for a SALE_PASSES key, else salePrice.
function SaleRules.salePriceOf(key: string, regular: number): number
	if SaleRules.NO_SALE[key] then
		return regular
	end
	local picked = SaleRules.SALE_PASSES[key]
	return if picked ~= nil then picked else SaleRules.salePrice(regular)
end

-- A saving percent as the shop shows it: rounded down to a multiple of 5, so it reads simply and is never more
-- than the truth (issue 2863, Derek 2026-12-10: "round savings like 62% to the nearest 5 like save 60%"). 0 for
-- under 5, and a caller shows no tag for 0.
function SaleRules.shownPercent(percent: number): number
	return math.max(0, math.floor(percent) // 5 * 5)
end

-- The sale tag's words for a card struck at `was` that Roblox sells at `live`: the real saving in percent, rounded
-- down to a multiple of 5 so it is never more than the truth ("80% off"), or nil when it shows under 5.
function SaleRules.offWords(was: number?, live: number?): string?
	if was == nil or live == nil or was <= 0 or live <= 0 or live >= was then
		return nil
	end
	local percent = SaleRules.shownPercent((was - live) * 100 / was)
	return if percent > 0 then `{percent}% off` else nil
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
