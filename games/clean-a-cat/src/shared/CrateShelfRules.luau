--!strict
-- CrateShelfRules: the Crates window (switch crateShelf, issue 2622; spec docs/design/clean-a-cat/features/
-- crate-shelf.md). Derek, 2026-12-09: "make the different crate opening from menu more obvious and make more variety
-- of crates and easy to tell which gives what type of pets / which your opening". From Catch a Cat Cafe's Market
-- crates tab: one card per crate, side by side, each with its own colour, picture and name, how many are held, the
-- pets inside (rarest last, a pet not owned yet as a shadow), what its pets do as a picture and a few words, its own
-- Open and its odds one tap away. A kind the player holds none of still shows (faded, with where it comes from) so
-- the crates on offer are seen; the Gift and Star crates only while held. The cards keep one order, so a child learns
-- where each crate sits. (crateHeldFirst, issue 4698; Derek 2026-12-25: "always have crates that you have qty of brought
-- to first slots so you can claim them easier instead of scrolling") With that switch the held crates come first, each
-- group in that same order (slots). Pure, so tests/specs/CrateShelfRules.spec.luau covers it; client only, nothing saved.
local CheckinRules = require(script.Parent:WaitForChild("CheckinRules"))
local ChristmasRules = require(script.Parent:WaitForChild("ChristmasRules"))
local CosmeticCrateRules = require(script.Parent:WaitForChild("CosmeticCrateRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local LiveFlags = require(script.Parent:WaitForChild("LiveFlags"))
local TrueWordsRules = require(script.Parent:WaitForChild("TrueWordsRules"))

local CrateShelfRules = {}

CrateShelfRules.FLAG = "crateShelf"
CrateShelfRules.HELD_FLAG = "crateHeldFirst"
CrateShelfRules.WINDOW = "CrateShelf"
CrateShelfRules.TITLE = "Crates"
CrateShelfRules.BADGE = "Crate"

-- Every card's place, left to right: the crates anyone gets first, then the rarer gifts.
-- (goldCrates, issue 2628) the gold crates sit after the plain ones, while held.
-- (snowCrate, issue 2674) the Snow Crate after Royal: while a winter event runs, and after it while held.
CrateShelfRules.ORDER = table.freeze({
	"normal",
	"garden",
	"good",
	"snow",
	"goldBubble",
	"goldGarden",
	"goldRoyal",
	"star",
	"gift",
}) :: { string }

-- Each crate's own colours (the band's top and bottom), so a crate is told apart by colour before its name is read.
-- No purple (Derek, 2026-12-09: the purple window look clashes).
CrateShelfRules.COLOURS = table.freeze({
	normal = table.freeze({ top = Color3.fromHex("9ED8FF"), bottom = Color3.fromHex("4DAEF0") }), -- Bubble: sky
	garden = table.freeze({ top = Color3.fromHex("A8E889"), bottom = Color3.fromHex("4FB84A") }), -- Garden: leaf
	good = table.freeze({ top = Color3.fromHex("FFE38A"), bottom = Color3.fromHex("F2B230") }), -- Royal: gold
	star = table.freeze({ top = Color3.fromHex("FFC79A"), bottom = Color3.fromHex("F28A4B") }), -- Star: sunset
	gift = table.freeze({ top = Color3.fromHex("FFC2DA"), bottom = Color3.fromHex("F27AAE") }), -- Gift: pink
	-- (goldCrates) the gold crates share one deep gold, its name saying which crate it is
	goldBubble = table.freeze({ top = Color3.fromHex("FFE066"), bottom = Color3.fromHex("D99A00") }),
	goldGarden = table.freeze({ top = Color3.fromHex("FFE066"), bottom = Color3.fromHex("D99A00") }),
	goldRoyal = table.freeze({ top = Color3.fromHex("FFE066"), bottom = Color3.fromHex("D99A00") }),
	-- (snowCrate) snow white with an ice blue edge, apart from the Bubble Crate's sky blue
	snow = table.freeze({ top = Color3.fromHex("C9ECFF"), bottom = Color3.fromHex("7CC6EE") }),
}) :: { [string]: { top: Color3, bottom: Color3 } }

-- What a crate's pets do, as a picture (UI/HUD/Icons, the same ones BonusPicRules uses) and the fewest words.
CrateShelfRules.DOES = table.freeze({
	tips = table.freeze({ icon = "Coins", text = "More tips" }),
	speed = table.freeze({ icon = "ShopGoldenSponge", text = "Quick wash" }),
	luck = table.freeze({ icon = "Sparkle", text = "Rarer cats" }),
	bells = table.freeze({ icon = "WinterBell", text = "More bells" }), -- (snowCrate) the Snow pets
}) :: { [string]: { icon: string, text: string } }

-- Where a crate comes from, for a card with none held: a picture and a few words. The Royal and Star Crates' check in
-- days are added by fromText, from the check in list in use (issue 3890).
CrateShelfRules.FROM = table.freeze({
	normal = table.freeze({ icon = "Calendar", text = "Check in and gifts" }),
	garden = table.freeze({ icon = "Quests", text = "Weekly quests" }),
	good = table.freeze({ icon = "Calendar", text = "Check in" }),
	star = table.freeze({ icon = "Calendar", text = "Check in" }),
	gift = table.freeze({ icon = "Gift", text = "Gift stand" }),
	goldBubble = table.freeze({ icon = "Crown", text = "Trophies tier 10" }),
	goldGarden = table.freeze({ icon = "Crown", text = "Trophies tier 15" }),
	goldRoyal = table.freeze({ icon = "Crown", text = "Trophies tier 20" }),
	-- (snowCrate) its price at the Event Booth: a bell and the number, no words needed
	snow = table.freeze({ icon = "WinterBell", text = tostring(ChristmasRules.SNOW_PRICE) }),
}) :: { [string]: { icon: string, text: string } }

export type Pet = { pet: string, rarity: string, owned: boolean }
export type Card = {
	kind: string,
	name: string, -- "Garden Crate"
	icon: string, -- the crate's picture (CrateRules.icon)
	count: number, -- held
	top: Color3,
	bottom: Color3,
	does: string, -- a DOES key: "tips", "speed", "luck" or "bells"
	doesIcon: string,
	doesText: string,
	fromIcon: string,
	fromText: string,
	pets: { Pet }, -- every pet inside, rarest last, as the chance list
	rare: string, -- the chance of an Epic or better: "12%"
	luck: string?, -- the luck counter's line ("Epic in 4"), when this crate has one and the count is known
	canOpen: boolean, -- one or more held
	canBuy: boolean, -- none held, but the crate window sells this kind for Robux (its odds beside the buy rows)
	gold: boolean, -- (goldCrates) a gold crate: Epic or better only, earned only
	-- (decorCrates, issue 3582) the Decor Crate's card: its pieces in place of pets (each the same chance among the
	-- open ones), the chance line's words in place of "Epic+", and no odds button (the chances are on the card)
	decor: { { id: string, icon: string, open: boolean } }?,
	rareLine: string?,
	-- (cosmeticCrates, issue 4743) the Cosmetic Crate's card: its looks in place of pets, the ones owned ticked, and every
	-- chance on the card itself, a line for each rarity, so it has no odds button either
	looks: { CosmeticCrateRules.Tile }?,
	chances: { CosmeticCrateRules.Line }?,
}

export type Inputs = {
	counts: { [string]: number }, -- held, by kind
	owned: { [string]: boolean }, -- the pets the player has, by name
	luck: { [string]: number }?, -- crates left to the sure Epic (CrateRules.luckLeft), by kind
	canBuy: boolean?, -- the Robux rows would show on the crate window (CrateRules.SHOP_KIND)
	types: boolean?, -- crateTypes (tests; LiveFlags when nil)
	kinds: boolean?, -- crateKinds (tests; LiveFlags when nil)
	keep: { string }?, -- (crateHeldFirst) kinds that keep their card with none held: on show in the open window
	snowEvent: boolean?, -- (snowCrate) the switch on and a winter event running: the Snow Crate shows with none held
	isOn: ((flag: string) -> boolean)?, -- for the picture (cratePics); LiveFlags when nil
	mixed: boolean?, -- cosmeticCrates (tests; its switch when nil): Snow pets come from the Bubble Crate too
}

-- What crate `kind`'s pets do: "speed" or "luck" when its pets have that power (CrateRules.POWERS), "bells" for the
-- Snow pets (snowCrate), else "tips". `noBells` (cosmeticCrates): the Snow pets inside bring tips, as in the Bubble Crate
-- and with no winter event.
function CrateShelfRules.does(
	kind: string,
	types: boolean?,
	kinds: boolean?,
	noBells: boolean?
): string
	for _, entry in CrateRules.odds(kind, types, kinds) do
		if CrateRules.isBellsPet(entry.pet) then
			if noBells then
				return "tips"
			end
			return "bells"
		end
		local power = CrateRules.POWERS[entry.pet]
		if power ~= nil and CrateShelfRules.DOES[power] ~= nil then
			return power
		end
	end
	return "tips"
end

-- A percent as the windows write it: whole numbers plain, else one decimal place (CrateViewRules.percentText).
local function percentText(percent: number): string
	local tenths = math.floor(percent * 10 + 0.5)
	if tenths % 10 == 0 then
		return `{tenths // 10}%`
	end
	return `{tenths / 10}%`
end

-- The chance of an Epic or better from crate `kind`, from the list the roll uses.
function CrateShelfRules.rareChance(kind: string, types: boolean?, kinds: boolean?): number
	local sum = 0
	for _, entry in CrateRules.odds(kind, types, kinds) do
		if entry.rarity == "Epic" or entry.rarity == "Legendary" then
			sum += entry.percent
		end
	end
	return sum
end

-- The same chance as words, "12%", for a row elsewhere (the booth's Snow Crate row, snowCrate).
function CrateShelfRules.rareText(kind: string, types: boolean?, kinds: boolean?): string
	return percentText(CrateShelfRules.rareChance(kind, types, kinds))
end

-- Whether crate `kind` gets a card: the Bubble Crate always; the Garden and Royal Crates while they are crate kinds
-- (crateKinds) or held; any other kind only while held.
-- (snowCrate) The Snow Crate while `snowEvent` (its switch on and a winter event running), faded with its price.
function CrateShelfRules.shows(
	kind: string,
	count: number,
	types: boolean?,
	kinds: boolean?,
	snowEvent: boolean?
): boolean
	if count > 0 or kind == CrateRules.SHOP_KIND then
		return true
	end
	if kind == CrateRules.SNOW_KIND then
		return snowEvent == true
	end
	if kind == CrateRules.GARDEN_KIND or kind == CrateRules.ROYAL_KIND then
		return CrateRules.kindsOn(kinds, types)
	end
	return false
end

-- The days of check in list `rewards` that give crate `kind`, in order.
function CrateShelfRules.checkinDays(kind: string, rewards: { CheckinRules.Reward }): { number }
	local days: { number } = {}
	for day, reward in rewards do
		if reward.crate == kind then
			table.insert(days, day)
		end
	end
	return days
end

-- (achieveLook, issue 5174) a gold crate's line names the tab as it is called now, with its trophy
local function trophyNow(kind: string, isOn: ((flag: string) -> boolean)?): boolean
	return CrateRules.isGold(kind) and (isOn or LiveFlags.isOn)("achieveLook")
end

-- Crate `kind`'s FROM words, with the check in days that give it for the Royal and Star Crates: "Check in day 7",
-- "Check in days 1 and 6". The list is the one the Daily tab draws (CheckinRules.rewards), so the two always agree.
function CrateShelfRules.fromText(kind: string, isOn: ((flag: string) -> boolean)?): string
	local text = TrueWordsRules.now(CrateShelfRules.FROM[kind].text, isOn) -- (trueWords)
	if trophyNow(kind, isOn) then
		return (string.gsub(text, "^Trophies", "Achievements"))
	end
	if kind ~= CrateRules.ROYAL_KIND and kind ~= "star" then
		return text
	end
	local on = isOn or LiveFlags.isOn
	local rewards = CheckinRules.rewards(
		on(CheckinRules.PLUS_FLAG),
		on(CheckinRules.BEST_FLAG),
		CheckinRules.noSkip(on),
		on(CheckinRules.RICH_FLAG)
	)
	local days = CrateShelfRules.checkinDays(kind, rewards)
	if #days == 0 then
		return text
	end
	if #days == 1 then
		return `{text} day {days[1]}`
	end
	-- "days 1 and 6", "days 1, 3 and 5"
	return `{text} days {table.concat(days, ", ", 1, #days - 1)} and {days[#days]}`
end

local function name(kind: string, types: boolean?, kinds: boolean?): string
	if kind == CrateRules.GIFT_KIND then
		return "Gift Crate"
	elseif kind == "star" then
		return "Star Crate"
	end
	return CrateRules.nameOf(kind, types, kinds)
end

-- The cards, in ORDER.
function CrateShelfRules.cards(inputs: Inputs): { Card }
	local types, kinds = inputs.types, inputs.kinds
	local out: { Card } = {}
	for _, kind in CrateShelfRules.ORDER do
		local count = math.max(0, math.floor(inputs.counts[kind] or 0))
		if
			not CrateShelfRules.shows(kind, count, types, kinds, inputs.snowEvent)
			and not (inputs.keep and table.find(inputs.keep, kind))
		then
			continue
		end
		local pets: { Pet } = {}
		for _, entry in CrateRules.odds(kind, types, kinds) do
			table.insert(
				pets,
				{ pet = entry.pet, rarity = entry.rarity, owned = inputs.owned[entry.pet] == true }
			)
		end
		local mixed = if inputs.mixed == nil then CosmeticCrateRules.on() else inputs.mixed
		local noBells = mixed and not (kind == CrateRules.SNOW_KIND and inputs.snowEvent == true)
		local does = CrateShelfRules.does(kind, types, kinds, noBells)
		local colours = CrateShelfRules.COLOURS[kind]
		local from = CrateShelfRules.FROM[kind]
		-- (bellsGone, issue 4744) the last one opened while the window is open keeps its card: no bell price on it
		local sold = kind == CrateRules.SNOW_KIND and ChristmasRules.gone(inputs.isOn)
		local luck: string? = nil
		local left = if inputs.luck then inputs.luck[kind] else nil
		if left ~= nil and CrateRules.hasLuck(kind, types, kinds) then
			local n = math.clamp(math.floor(left), 1, CrateRules.LUCK_COUNT)
			luck = if n == 1 then "Next is Epic!" else `Epic in {n}`
		end
		table.insert(out, {
			kind = kind,
			name = name(kind, types, kinds),
			icon = CrateRules.icon(kind, inputs.isOn),
			count = count,
			top = colours.top,
			bottom = colours.bottom,
			does = does,
			doesIcon = CrateShelfRules.DOES[does].icon,
			doesText = CrateShelfRules.DOES[does].text,
			fromIcon = if sold
				then "Check"
				elseif trophyNow(kind, inputs.isOn) then "Trophy"
				else from.icon,
			fromText = if sold then "All opened" else CrateShelfRules.fromText(kind, inputs.isOn),
			pets = pets,
			rare = percentText(CrateShelfRules.rareChance(kind, types, kinds)),
			luck = luck,
			canOpen = count > 0,
			canBuy = count <= 0 and kind == CrateRules.SHOP_KIND and inputs.canBuy == true,
			gold = CrateRules.isGold(kind),
		})
	end
	return out
end

-- (cosmeticCrates, issue 4743) The Cosmetic Crate's card, always shown: `owned` its looks owned, `luckLeft` the crates
-- to its sure Legendary (nil once both are owned).
function CrateShelfRules.cosmeticCard(held: number, owned: { string }, luckLeft: number?): Card
	return {
		kind = CosmeticCrateRules.KIND,
		name = CosmeticCrateRules.NAME,
		icon = CosmeticCrateRules.ICON,
		count = held,
		top = CosmeticCrateRules.COLOURS.top,
		bottom = CosmeticCrateRules.COLOURS.bottom,
		does = "looks",
		doesIcon = CosmeticCrateRules.ICON,
		doesText = "New looks",
		fromIcon = "Gift",
		fromText = "Quests and gifts",
		pets = {},
		rare = "",
		luck = CosmeticCrateRules.luckText(luckLeft),
		canOpen = held > 0,
		canBuy = false,
		gold = false,
		looks = CosmeticCrateRules.tiles(owned),
		chances = CosmeticCrateRules.lines(owned),
	}
end

-- `cards` with `card` right after the Royal Crate's place.
function CrateShelfRules.afterRoyal(cards: { Card }, card: Card): { Card }
	local royal = table.find(CrateShelfRules.ORDER, CrateRules.ROYAL_KIND) or 0
	local at = 1
	for index, other in cards do
		local place = table.find(CrateShelfRules.ORDER, other.kind)
		if place and place <= royal then
			at = index + 1
		end
	end
	local out = table.clone(cards)
	table.insert(out, at, card)
	return out
end

-- (crateHeldFirst, issue 4698) The cards in the slots they stand in: the crates held first, then the rest, both in the
-- order given. `was`: the kinds as they stand in the window while it is open. They keep their slots, also one that ran
-- out, so nothing moves under the player's finger; a crate new to the row goes to its end.
function CrateShelfRules.slots(cards: { Card }, was: { string }?): { Card }
	local out: { Card } = {}
	if was then
		for _, kind in was do
			for _, card in cards do
				if card.kind == kind then
					table.insert(out, card)
				end
			end
		end
		for _, card in cards do
			if not table.find(was, card.kind) then
				table.insert(out, card)
			end
		end
		return out
	end
	for _, held in { true, false } do
		for _, card in cards do
			if (card.count > 0) == held then
				table.insert(out, card)
			end
		end
	end
	return out
end

-- (shelfWhole, issue 3874) What the cards show, as one string: two lists with the same key draw the same shelf, so the
-- window keeps the cards it has. A new Card field that shows on the card goes in here too.
function CrateShelfRules.cardsKey(cards: { Card }): string
	local parts: { string } = {}
	local function add(...: unknown)
		for index = 1, select("#", ...) do
			table.insert(parts, tostring((select(index, ...))))
		end
	end
	for _, card in cards do
		add("card", card.kind, card.name, card.icon, card.count, card.top, card.bottom)
		add(card.doesIcon, card.doesText, card.fromIcon, card.fromText)
		add(card.rare, card.rareLine, card.luck, card.canOpen, card.canBuy, card.gold)
		for _, pet in card.pets do
			add("pet", pet.pet, pet.rarity, pet.owned)
		end
		local decor = card.decor
		if decor then
			for _, piece in decor do
				add("piece", piece.id, piece.icon, piece.open)
			end
		end
		for _, look in card.looks or ({} :: { CosmeticCrateRules.Tile }) do
			add("look", look.id, look.icon, look.rarity, look.owned)
		end
		for _, line in card.chances or ({} :: { CosmeticCrateRules.Line }) do
			add("chance", line.rarity, line.text)
		end
	end
	return table.concat(parts, "|")
end

-- The crates held in all, for the window's title line: "3 crates to open", or "" with none.
function CrateShelfRules.heldLine(cards: { Card }): string
	local total = 0
	for _, card in cards do
		total += card.count
	end
	if total <= 0 then
		return ""
	end
	return if total == 1 then "1 crate to open" else `{total} crates to open`
end

-- The roll's title while crate `kind` opens: "Opening Garden Crate", so the player sees which one it was.
function CrateShelfRules.rollTitle(kind: string?, types: boolean?, kinds: boolean?): string
	local clean = if kind then CrateRules.cleanKind(kind) else nil
	if clean == nil then
		return "Opening your crate..."
	end
	return `Opening {name(clean, types, kinds)}`
end

return table.freeze(CrateShelfRules)
