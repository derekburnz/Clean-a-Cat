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

-- The sale's end (issue 3062, QA pick in PR 3059): it ends with the Winter Bells event, Mon 2027-01-04 00:00 UTC (Sun
-- Jan 3, 7 PM Eastern), and is never extended (Derek: "Sale end date set on launch day, never extended"). Behind the
-- switch saleEnds, off by default: with it on, the cards say the plain date (no countdown, no "hurry") and from
-- ENDS_AT on no struck price shows, even if the store-setup regular-prices run is late.
SaleRules.ENDS_FLAG = "saleEnds"
SaleRules.ENDS_AT = 1799020800 -- os.time() of 2027-01-04 00:00:00 UTC
-- The day as the Winter Bells window says it (ChristmasRules.FINISH_TEXT, issue 2962): one moment, one date (issue 3890).
SaleRules.ENDS_WORDS = "Sale ends Jan 3"
SaleRules.ENDS_SHORT = "Ends Jan 3" -- the chip on the big Featured card's picture, under its sale tag
SaleRules.ENDS_LABEL = "Launch sale, ends Jan 3"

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
	CatPass2 = 199, -- season 2's, the same price (issue 4769)
	GachaOne = 49, -- (issue 2194) snow globe rolls x1, x5 and x10, event-gacha spec; Derek may change them
	GachaFive = 229,
	GachaTen = 449,
	ThankYou = 25, -- the Thank You item (issue 2359, monetization-deep-dive pick 3): 12 on the sale (half, rounded down)
	StylishPack = 199, -- (issue 2361) the looks packs, never on the sale (NO_SALE)
	RoyalPack = 199,
	AdventurePack = 199, -- (accessoryPacks, issue 2995) the accessory packs, never on the sale either; 199 since issue 3998
	DreamyPack = 199,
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

-- True when the sale is on and has not ended: launchSale on and, with saleEnds on, `now` (os.time() when nil, which is
-- UTC seconds) before ENDS_AT.
function SaleRules.running(isOn: (flag: string) -> boolean, now: number?): boolean
	if not isOn(SaleRules.FLAG) then
		return false
	end
	return not isOn(SaleRules.ENDS_FLAG) or (now or os.time()) < SaleRules.ENDS_AT
end

-- Seconds from `now` (os.time() when nil) to ENDS_AT, or nil once it has passed: a screen drawn before the end asks for
-- one more look then, so an open game drops its struck prices too (issue 4389).
function SaleRules.untilEnd(now: number?): number?
	local left = SaleRules.ENDS_AT - (now or os.time())
	return if left > 0 then left else nil
end

-- The plain end date for a card on the sale ("Sale ends Jan 3"), or nil when saleEnds is off or the sale is not running.
function SaleRules.endsWords(isOn: (flag: string) -> boolean, now: number?): string?
	if isOn(SaleRules.ENDS_FLAG) and SaleRules.running(isOn, now) then
		return SaleRules.ENDS_WORDS
	end
	return nil
end

-- The sale tag's fallback words: "Launch sale", with its end date when saleEnds is on.
function SaleRules.labelOf(isOn: (flag: string) -> boolean): string
	return if isOn(SaleRules.ENDS_FLAG) then SaleRules.ENDS_LABEL else SaleRules.LABEL
end

-- The struck price to show beside `live` (the price Roblox charges), or nil: only while the sale is running
-- (SaleRules.running: never after ENDS_AT with saleEnds on), a regular price known for `key` and `live` really below it.
function SaleRules.was(
	regular: { [string]: number },
	key: string,
	live: number?,
	isOn: (flag: string) -> boolean,
	now: number?
): number?
	local full = regular[key]
	if not SaleRules.running(isOn, now) or full == nil or live == nil or live >= full then
		return nil
	end
	return full
end

return table.freeze(SaleRules)
