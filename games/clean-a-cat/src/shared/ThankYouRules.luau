--!strict
-- ThankYouRules: the Thank You item (issue 2359, monetization-deep-dive section 4 pick 3), behind the switch
-- thankYouItem, off by default. A 25 Robux developer product (12 on the launch sale, SaleRules.salePrice) a player
-- can buy again. Nothing in it is random, so there are no odds to show.
--
-- What a buy gives: a gold heart on the buyer's spa sign and gate name sign (SpaSignController) and a gold heart
-- before their name in chat (ThankYouController), and, with topSupporters on, the receipt's Robux on the Top
-- Supporters board (PurchaseService counts every receipt; nothing here adds to it).
--
-- Guards against a spend race for a young audience (Review-QA on PR 2355, monetization-policy):
--   - the heart and the chat tag are the same after one buy or many: buying again shows nothing new but the board;
--   - no "buy again" prompt, toast or timer; after a buy the player sees one "Thank you!" and nothing opens;
--   - at most DAILY_MAX buys a UTC day: the server opens no prompt past it (a receipt Roblox sends is still granted);
--   - one prompt each PROMPT_SECONDS, so a fast tapper cannot stack prompts.
-- The save field `thanks` (SaveSchema) holds the count, all time and today. Pure, so tests/specs/ThankYouRules.spec.luau
-- covers it.
local ThankYouRules = {}

ThankYouRules.FLAG = "thankYouItem"
ThankYouRules.PRODUCT = "ThankYou" -- the key in Products and SaleRules.REGULAR_PRODUCTS
ThankYouRules.ATTRIBUTE = "ThankYouHeart" -- Player: true once they have bought it, while the switch is on
ThankYouRules.DAILY_MAX = 5 -- buys a UTC day
ThankYouRules.PROMPT_SECONDS = 10 -- the least gap between two prompts for one player
ThankYouRules.REQUEST_PER_SECOND = 0.5 -- RequestThankYou: one each 2 seconds
ThankYouRules.DAY_SECONDS = 86400

ThankYouRules.HEART = "\u{2665}" -- a plain heart glyph, drawn gold: no upload needed
ThankYouRules.GOLD = "F5C542"
ThankYouRules.CHAT_TAG = `<font color="#{ThankYouRules.GOLD}">{ThankYouRules.HEART}</font> `
ThankYouRules.THANKS_TEXT = "Thank you!"

export type Record = { count: number, day: number, today: number }

-- A whole number from 0 up; anything else is 0.
local function whole(value: unknown): number
	if type(value) ~= "number" or value ~= value or value < 0 or value == math.huge then
		return 0
	end
	return math.floor(value)
end

-- The UTC day number of a time in seconds.
function ThankYouRules.dayOf(now: number): number
	return math.floor(whole(now) / ThankYouRules.DAY_SECONDS)
end

-- The save's `thanks` field, read safely: a missing or broken one is no buys.
function ThankYouRules.clean(raw: unknown): Record
	if type(raw) ~= "table" then
		return { count = 0, day = 0, today = 0 }
	end
	local data = raw :: { [any]: unknown }
	return { count = whole(data.count), day = whole(data.day), today = whole(data.today) }
end

-- Buys made on the UTC day of `now`.
function ThankYouRules.todayCount(raw: unknown, now: number): number
	local record = ThankYouRules.clean(raw)
	return if record.day == ThankYouRules.dayOf(now) then record.today else 0
end

-- Whether a prompt may open: under DAILY_MAX today and PROMPT_SECONDS since the last one (`last`, os.clock, nil for
-- none) at `clock`.
function ThankYouRules.mayPrompt(raw: unknown, now: number, last: number?, clock: number): boolean
	if ThankYouRules.todayCount(raw, now) >= ThankYouRules.DAILY_MAX then
		return false
	end
	return last == nil or clock - last >= ThankYouRules.PROMPT_SECONDS
end

-- The record after one granted buy at `now`. A new record, never the old one. Never refused: a receipt Roblox sent
-- is always granted, also past DAILY_MAX (that limit is only on prompts).
function ThankYouRules.add(raw: unknown, now: number): Record
	local record = ThankYouRules.clean(raw)
	local day = ThankYouRules.dayOf(now)
	local today = if record.day == day then record.today else 0
	return { count = record.count + 1, day = day, today = today + 1 }
end

-- Whether the record shows the heart: bought at least once.
function ThankYouRules.hasHeart(raw: unknown): boolean
	return ThankYouRules.clean(raw).count > 0
end

-- The chat prefix for a message: the gold heart before the name for a buyer, the name as it was otherwise.
function ThankYouRules.prefix(prefix: string, heart: boolean): string
	return if heart then ThankYouRules.CHAT_TAG .. prefix else prefix
end

return table.freeze(ThankYouRules)
