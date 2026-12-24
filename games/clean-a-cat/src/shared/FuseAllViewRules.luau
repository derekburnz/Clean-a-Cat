--!strict
-- FuseAllViewRules: what the Fuse all confirm shows with the switch fuseAllClear on (issue 4196, Derek 2026-12-23:
-- "make the fuse all menu better"). Pure view rules for UI/FuseAllPanel; nothing here decides a fuse.
--
--   FuseAllViewRules.cards(plan)     one card per pet: the pets that go in (by star, with how many) and the pets the
--                                    player ends up with. A plan fuses star by star, so nine one star pets were two
--                                    cards (x9 > x3, then x3 > x1); here they are one: nine at one star > one at three.
--   FuseAllViewRules.counts(cards)   how many pets go in and how many come out, over every card
--   FuseAllViewRules.sides(cards)    the most groups any card has on its in side and on its out side
--   FuseAllViewRules.cardWidth(tier, ins, outs)   a card's width in design px for that many groups a side
--   FuseAllViewRules.fit(roomW, roomH, count, ins, outs, short)   the look the cards take in a list `roomW` by
--                                    `roomH` design px: the largest pictures at which every card shows with no
--                                    scroll, then as few cards across as still fit (rows, as the Quests window's
--                                    Awards). Nothing fits: the smallest look, as many across as fit, and it scrolls.
--   FuseAllViewRules.says(card)      the card in words, for a screen reader and the gate
--   FuseAllViewRules.goWords(used)   the confirm button's words
--   FuseAllViewRules.sumWords(used, made)   the line beside the title
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))
local FuseAllRules = require(script.Parent:WaitForChild("FuseAllRules"))

local FuseAllViewRules = {}

FuseAllViewRules.FLAG = "fuseAllClear"

export type Group = { star: number, count: number }
export type Card = { kind: string, rarity: string, ins: { Group }, outs: { Group } }

-- A look for the cards, in design px: the card's height, the round picture, the "x9" words, a star, the pet's name.
export type Tier = { card: number, pic: number, say: number, star: number, name: number }
export type Fit = {
	tier: Tier,
	cols: number,
	lines: number,
	cardW: number,
	height: number,
	scrolls: boolean,
}

FuseAllViewRules.BIG = { card = 132, pic = 96, say = 32, star = 26, name = 24 } :: Tier
FuseAllViewRules.ROOMY = { card = 104, pic = 76, say = 28, star = 22, name = 21 } :: Tier
FuseAllViewRules.FULL = { card = 80, pic = 56, say = 24, star = 18, name = 19 } :: Tier
FuseAllViewRules.SHORT = { card = 64, pic = 46, say = 21, star = 16, name = 17 } :: Tier
FuseAllViewRules.GAP = 8 -- between cards, both ways
FuseAllViewRules.MAX_COLS = 3
FuseAllViewRules.PAD = 12 -- inside a card, each side
FuseAllViewRules.SPACE = 6 -- between a card's pieces

function FuseAllViewRules.cards(plan: FuseAllRules.Plan): { Card }
	local cards: { Card } = {}
	local at: { [string]: number } = {}
	local times: { { [number]: number } } = {}
	for _, row in plan.rows do
		local index = at[row.kind]
		if index == nil then
			local card: Card = { kind = row.kind, rarity = row.rarity, ins = {}, outs = {} }
			local none: { [number]: number } = {}
			table.insert(cards, card)
			table.insert(times, none)
			index = #cards
			at[row.kind] = index
		end
		times[index][row.star] = (times[index][row.star] or 0) + row.times
	end
	for index, card in cards do
		local byStar = times[index]
		for star = 1, CrateRules.MAX_STAR do
			-- at each star: the fuses below make pets, the fuses here use them up
			local made = byStar[star - 1] or 0
			local used = (byStar[star] or 0) * CrateRules.FUSE_COUNT
			if used > made then
				table.insert(card.ins, { star = star, count = used - made })
			elseif made > used then
				table.insert(card.outs, { star = star, count = made - used })
			end
		end
		-- the best pet first on the out side: it is what the player came for
		table.sort(card.outs, function(a: Group, b: Group): boolean
			return a.star > b.star
		end)
	end
	return cards
end

function FuseAllViewRules.counts(cards: { Card }): (number, number)
	local used, made = 0, 0
	for _, card in cards do
		for _, group in card.ins do
			used += group.count
		end
		for _, group in card.outs do
			made += group.count
		end
	end
	return used, made
end

function FuseAllViewRules.sides(cards: { Card }): (number, number)
	local ins, outs = 1, 1
	for _, card in cards do
		ins = math.max(ins, #card.ins)
		outs = math.max(outs, #card.outs)
	end
	return ins, outs
end

-- The room "x99" takes at a tier, and the middle column with the pet's name over the arrow.
function FuseAllViewRules.countWidth(tier: Tier): number
	return math.ceil(tier.say * 1.9)
end

function FuseAllViewRules.midWidth(tier: Tier): number
	return math.ceil(tier.pic * 1.7)
end

-- The out side's picture stands on a gold round this much wider than an in side's picture.
function FuseAllViewRules.rimOf(tier: Tier): number
	return math.max(3, math.floor(tier.pic / 16))
end

function FuseAllViewRules.cardWidth(tier: Tier, ins: number, outs: number): number
	local space = FuseAllViewRules.SPACE
	local group = tier.pic + space + FuseAllViewRules.countWidth(tier)
	local rims = outs * 2 * FuseAllViewRules.rimOf(tier)
	return 2 * FuseAllViewRules.PAD
		+ (ins + outs) * group
		+ rims
		+ FuseAllViewRules.midWidth(tier)
		+ (ins + outs) * space
end

local function colsFor(roomW: number, cardW: number, count: number): number
	local gap = FuseAllViewRules.GAP
	local across = math.floor((roomW + gap) / (cardW + gap))
	return math.clamp(across, 1, math.min(FuseAllViewRules.MAX_COLS, math.max(count, 1)))
end

local function heightOf(tier: Tier, lines: number): number
	return lines * tier.card + math.max(lines - 1, 0) * FuseAllViewRules.GAP
end

function FuseAllViewRules.fit(
	roomW: number,
	roomH: number,
	count: number,
	ins: number,
	outs: number,
	short: boolean
): Fit
	local tiers: { Tier } = if short
		then { FuseAllViewRules.FULL, FuseAllViewRules.SHORT }
		else { FuseAllViewRules.BIG, FuseAllViewRules.ROOMY, FuseAllViewRules.FULL }
	local n = math.max(count, 1)
	for _, tier in tiers do
		local cardW = FuseAllViewRules.cardWidth(tier, ins, outs)
		if cardW > roomW then
			continue
		end
		local most = colsFor(roomW, cardW, n)
		-- as few across as still show whole: rows fill the room from the top, as a list does
		for cols = 1, most do
			local lines = math.ceil(n / cols)
			local height = heightOf(tier, lines)
			if height <= roomH then
				return {
					tier = tier,
					cols = cols,
					lines = lines,
					cardW = cardW,
					height = height,
					scrolls = false,
				}
			end
		end
	end
	local tier = tiers[#tiers]
	local cardW = math.min(FuseAllViewRules.cardWidth(tier, ins, outs), math.max(roomW, 1))
	local cols = colsFor(roomW, cardW, n)
	local lines = math.ceil(n / cols)
	return {
		tier = tier,
		cols = cols,
		lines = lines,
		cardW = cardW,
		height = heightOf(tier, lines),
		scrolls = true,
	}
end

local function groupWords(groups: { Group }): string
	local parts: { string } = {}
	for _, group in groups do
		table.insert(parts, `{group.count} at star {group.star}`)
	end
	return table.concat(parts, " and ")
end

function FuseAllViewRules.says(card: Card): string
	return `{card.kind}: {groupWords(card.ins)} become {groupWords(card.outs)}`
end

function FuseAllViewRules.goWords(used: number): string
	return `Fuse {used} pets`
end

function FuseAllViewRules.sumWords(used: number, made: number): string
	return `{used} pets become {made} stronger {if made == 1 then "pet" else "pets"}`
end

return FuseAllViewRules
