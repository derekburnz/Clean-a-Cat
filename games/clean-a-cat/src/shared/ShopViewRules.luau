--!strict
-- ShopViewRules: what the shop's Passes page (UI/ShopWindow, issue 518 and 526 item 8) shows, from Passes. One card
-- per game pass in Passes.KEYS order, drawn only while its real Robux price is known (the ReplicatedStorage
-- attribute Passes.PRICE_PREFIX .. key, which PassService reads from Roblox once the owner has created the pass), so
-- every price shows before Roblox's own prompt. A pass the player owns says Owned and has no button. No coins are
-- sold, nothing says "hurry" or "only today". With `isOn`: 3x Coins has a card only once 2x is owned (Passes.offered,
-- switch coinLadder, issue 1031), 4x Coins only once 3x is owned (switch quadCoins, issue 2368), and with launchSale
-- a card on sale carries `was`, its true regular price, to show struck through beside the price (SaleRules, issue
-- 1032). Pure, so tests/specs/ShopViewRules.spec.luau covers it.
local BuilderGoneRules = require(script.Parent:WaitForChild("BuilderGoneRules"))
local PassInfoRules = require(script.Parent:WaitForChild("PassInfoRules"))
local Passes = require(script.Parent:WaitForChild("Passes"))
local SaleRules = require(script.Parent:WaitForChild("SaleRules"))

local ShopViewRules = {}

ShopViewRules.WINDOW = "Shop"
ShopViewRules.EMPTY = "Nothing here yet. Come back soon!"

export type Card = {
	key: string,
	name: string,
	text: string,
	icon: string, -- an Icons name
	badge: string?, -- the corner tag on the picture: "x2", "+1"
	price: number,
	owned: boolean,
	was: number?, -- launchSale: the regular price, struck through; nil when not on sale
	off: string?, -- the sale's percent words, from the store price (ownPrice)
	locked: boolean?, -- coinSideBySide: 3x Coins before 2x is owned: greyed, no Buy, points to the 2x card
}

-- (coinSideBySide) What a greyed card says it needs: the key of the card it points to, and the words.
ShopViewRules.NEEDS = table.freeze({ TripleCoins = "DoubleCoins" }) :: { [string]: string }
ShopViewRules.NEEDS_WORDS = "Needs 2x"

-- `short`: the card's words, shorter than Passes.INFO's so five cards fit a phone held sideways.
type Look = { icon: string, badge: string?, short: string? }

local LOOK: { [string]: Look } = {
	-- Model-Agent's shop pictures (issues 1030, 1031) carry their own x2, x3 or +1, so the cards draw no tag
	DoubleCoins = { icon = "ShopCoins2x", short = "Double coins on cats you wash by hand" },
	TripleCoins = { icon = "ShopCoins3x", short = "Triple coins on hand washes, in place of 2x" },
	QuadCoins = { icon = "ShopCoins4x", short = "4x coins on hand washes, in place of 3x" }, -- issue 2368
	SecondBuilder = { icon = "ShopBuilder2", short = "Build a tub and a room at once" },
	GoldenSponge = { icon = "ShopGoldenSponge", short = "Gold sponge, +20% on hand washes" },
	Lou = { icon = "ShopExtraWorker", short = "A third helper with his own stand" },
	SecondPetSlot = { icon = "ShopPetSlot2", short = "A second pet for you and helpers" },
}

-- Switch shopRevamp (issue 1030, Derek's playtest of 2026-11-27: "monetization shop needs a complete revamp and the
-- robux text is hard to read ... do better mono pics in shop they kinda suck and suck at selling it properly"; Growth's
-- docs/growth/shop-layout-research.md): one featured card, bigger, on the left; the rest in a two by two grid beside
-- it; each with its picture large, its name, ONE short line of what it does, and the price in white words with an ink
-- outline on the green button. No "best value" ribbons, no stock counters, nothing that says hurry.
ShopViewRules.REVAMP_FLAG = "shopRevamp"
-- What each pass does, in one short line (the picture shows the x2, x3 or +1).
ShopViewRules.LINE = table.freeze({
	DoubleCoins = "2x coins",
	TripleCoins = "3x coins",
	QuadCoins = "4x coins",
	SecondBuilder = "2 builds at once",
	GoldenSponge = "+20% wash coins",
	Lou = "A third helper",
	SecondPetSlot = "You and helpers",
}) :: { [string]: string }
-- Switch shopCheapFirst (issue 5145): each line says what the pass does for you, a fact in a few plain words.
ShopViewRules.CHEAP_FLAG = "shopCheapFirst"
ShopViewRules.DOES = table.freeze({
	DoubleCoins = "Every wash pays double",
	TripleCoins = "Every wash pays triple",
	QuadCoins = "Every wash pays 4 times",
	GoldenSponge = "+20% on your washes",
	Lou = "Washes cats for you",
	SecondPetSlot = "Use two pets at once",
}) :: { [string]: string }
-- The same while the coin passes leave the helpers' washes out (coinsAll off).
ShopViewRules.DOES_BY_HAND = table.freeze({
	DoubleCoins = "Your washes pay double",
	TripleCoins = "Your washes pay triple",
	QuadCoins = "Your washes pay 4 times",
}) :: { [string]: string }
-- Switch shopInfo (issue 1255, needs shopRevamp): a round "i" on the cards whose pass needs more than one line opens a
-- small card with the card's name as its title and at most three short lines (INFO_LINES lines of at most INFO_WIDTH characters each).
-- It has no price and no Buy: the card keeps those, and a tap on the card or its Buy still goes to Roblox's own prompt.
ShopViewRules.INFO_FLAG = "shopInfo"
ShopViewRules.INFO_LINES = 3
ShopViewRules.INFO_WIDTH = 60
export type Info = { lines: { string }, pics: { PassInfoRules.Pic }? }
ShopViewRules.INFO = table.freeze({
	GoldenSponge = {
		lines = {
			"Gold bubbles every time you scrub.",
			"+20% coins on every cat you wash by hand.",
			"Stacks with 2x and 3x coins. Helpers' pay is not changed.",
		},
	},
	SecondPetSlot = {
		lines = {
			"Have a second pet beside you.",
			"Every helper you hire gets a second pet too.",
			"More pets means more boosts.",
		},
	},
	SecondBuilder = {
		lines = {
			"Build a tub or station and a room at the same time.",
			"Two builds run at once instead of one after another.",
		},
	},
	Lou = {
		lines = {
			"A third helper with a wash stand of their own.",
			"They wash cats for you and pay you coins.",
		},
	},
}) :: { [string]: Info }

-- The info card for a pass, or nil when its one line says enough.
-- `isOn` (LiveFlags.isOn): with spongeBig the Golden Sponge's lines carry its new number.
function ShopViewRules.infoOf(key: string, isOn: ((flag: string) -> boolean)?): Info?
	if BuilderGoneRules.gone(key, isOn) then
		return nil
	end
	if isOn and isOn(PassInfoRules.FLAG) then
		-- (passInfo, issue 3388) every pass, pack and Every Pass has richer lines and a row of pictures
		local rich = PassInfoRules.infoOf(key, isOn)
		if rich then
			return { lines = rich.lines, pics = rich.pics }
		end
	end
	local info = ShopViewRules.INFO[key]
	if info == nil or key ~= "GoldenSponge" then
		return info
	end
	local lines: { string } = {}
	for index, line in info.lines do
		lines[index] = Passes.spongeText(line, isOn)
	end
	return { lines = lines }
end

-- The passes that can be the featured card, best first: what a new player feels at once (Growth: "passes ordered by
-- what a new player needs first"). The first one priced and not owned is featured; else the first card not owned.
ShopViewRules.FEATURE_ORDER =
	table.freeze({ "DoubleCoins", "TripleCoins", "QuadCoins", "SecondBuilder" }) :: { string }

local function whole(raw: unknown): number?
	if type(raw) ~= "number" or raw ~= raw or raw <= 0 or raw == math.huge then
		return nil
	end
	return math.floor(raw)
end

-- The cards in shop order. `price(key)` reads the price attribute, `owns(key)` the player's pass attribute. (ownPrice)
-- `store(key)` reads the price the sale is about, where `price` is the player's own.
function ShopViewRules.cards(
	price: (key: string) -> unknown,
	owns: (key: string) -> boolean,
	isOn: ((flag: string) -> boolean)?,
	store: ((key: string) -> unknown)?
): { Card }
	local out: { Card } = {}
	local flags: (flag: string) -> boolean = isOn
		or function(_flag: string): boolean
			return false
		end
	for _, key in Passes.KEYS do
		local info = Passes.INFO[key]
		local robux = whole(price(key))
		if info and robux and Passes.shown(key, owns, flags) then
			local look: Look = LOOK[key] or { icon = "Star", badge = nil, short = nil }
			local full = whole(if store then store(key) else nil) or robux
			local was = SaleRules.was(SaleRules.REGULAR_PASSES, key, full, flags)
			if was ~= nil and robux >= was then
				was = nil
			end
			table.insert(out, {
				key = key,
				name = info.name,
				text = if key == "GoldenSponge"
					then Passes.spongeText(look.short or info.text, flags)
					else Passes.coinsText(look.short or info.text, flags), -- (coinsAll) 2x and 3x: "every cat"
				icon = look.icon,
				badge = look.badge,
				price = robux,
				owned = owns(key),
				was = was,
				off = SaleRules.offWords(was, full),
				locked = if Passes.locked(key, owns, flags) then true else nil,
			})
		end
	end
	return out
end

-- The featured card (or nil when every pass is owned) and the rest: the passes not owned in shop order, then the
-- owned ones, so what can still be bought comes first.
function ShopViewRules.arrange(cards: { Card }): (Card?, { Card })
	local featured: Card? = nil
	for _, key in ShopViewRules.FEATURE_ORDER do
		for _, card in cards do
			if featured == nil and card.key == key and not card.owned and not card.locked then
				featured = card
			end
		end
	end
	if featured == nil then
		for _, card in cards do
			if featured == nil and not card.owned and not card.locked then
				featured = card
			end
		end
	end
	local rest: { Card } = {}
	for _, owned in { false, true } do
		for _, card in cards do
			if card ~= featured and card.owned == owned then
				table.insert(rest, card)
			end
		end
	end
	return featured, rest
end

-- A card's one line with shopRevamp.
function ShopViewRules.lineOf(card: Card, isOn: ((flag: string) -> boolean)?): string
	local line = ShopViewRules.LINE[card.key] or card.text
	if isOn ~= nil and isOn(ShopViewRules.CHEAP_FLAG) then
		local byHand = if isOn(Passes.ALL_FLAG) then nil else ShopViewRules.DOES_BY_HAND[card.key]
		line = byHand or ShopViewRules.DOES[card.key] or line
	end
	return if card.key == "GoldenSponge"
		then Passes.spongeText(line, isOn)
		else Passes.coinsText(line, isOn)
end

-- The price on a card's button, in words every font draws: "199 Robux" (Roblox's private-use Robux sign is not in
-- every font, and a box in its place would hide the price).
function ShopViewRules.priceText(robux: number): string
	return `{robux} Robux`
end

-- The price row on a Buy button (issue 1150): the struck regular price and the sale price side by side must stay
-- inside the button. `room` is the button's width in design px and `measure(text, size)` a word's drawn width in
-- design px (TextService). Each word also carries its ink outline (OUTLINE each side) and the row keeps PAD clear
-- at each end. The gap narrows first, then the sale price steps down one size at a time; no word ever goes under
-- FLOOR. With no struck price only the price itself is fitted. Returns the price size, the struck size and the gap.
ShopViewRules.FLOOR = 19 -- design px: Kit's text floor, 14 real px at the smallest scale
ShopViewRules.OUTLINE = 3 -- Kit.outlined's stroke, each side
ShopViewRules.PAD = 3 -- design px kept clear inside each end of the button
ShopViewRules.GAPS = { 8, 4 }

function ShopViewRules.fitPrice(
	was: number?,
	price: number,
	size: number,
	room: number,
	measure: (text: string, size: number) -> number
): (number, number, number)
	local floor = ShopViewRules.FLOOR
	local priceWords = ShopViewRules.priceText(price)
	local wasWords = if was then tostring(was) else nil
	local function width(priceSize: number, wasSize: number, gap: number): number
		local w = measure(priceWords, priceSize) + 2 * ShopViewRules.OUTLINE + 2 * ShopViewRules.PAD
		if wasWords then
			w += gap + measure(wasWords, wasSize) + 2 * ShopViewRules.OUTLINE
		end
		return w
	end
	local priceSize = math.max(size, floor)
	local function wasOf(p: number): number
		return math.max(p - 4, floor)
	end
	for _, gap in ShopViewRules.GAPS do
		if width(priceSize, wasOf(priceSize), gap) <= room then
			return priceSize, wasOf(priceSize), gap
		end
	end
	local gap = ShopViewRules.GAPS[#ShopViewRules.GAPS]
	while priceSize > floor and width(priceSize, wasOf(priceSize), gap) > room do
		priceSize -= 1
	end
	return priceSize, wasOf(priceSize), gap
end

return table.freeze(ShopViewRules)
