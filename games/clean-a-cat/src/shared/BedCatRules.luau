--!strict
-- BedCatRules (switch bedCat, issue 5185; Derek 2026-12-29: "have it so cats you have cleaned/unlocked in index you can
-- swap into his spot and they give bonuses"): which cat sits on the spa's cat bed, and what it gives. Suds is there by
-- default and gives nothing. Once the Main Quests are done the player may put any cat with the Index's Washed stamp in
-- his place: one small bonus while it sits there, of the pets' perk kinds and under the same caps (PerkRules.total).
--
-- The bonus: each cat has one perk, taken in turn from PERKS by its place in its rarity's full list, and the size comes
-- from its rarity alone (SHARES), so a rarer cat always gives more. The most is well under one Epic pet's line, so
-- picking a cat is a choice and never a must. A new cat goes at the end of its rarity's list, else others' perks move.
-- (tuning section 26, rows bed.perk and bed.share; change them there and here together)
--
-- save.bedCat holds the cat's name, nil for Suds. A name this server does not know reads as Suds and stays in the save.
-- Pure, so tests/specs/BedCatRules.spec.luau covers it.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local GuideRules = require(script.Parent:WaitForChild("GuideRules"))
local IndexRules = require(script.Parent:WaitForChild("IndexRules"))
local PerkRules = require(script.Parent:WaitForChild("PerkRules"))
local SudsRules = require(script.Parent:WaitForChild("SudsRules"))

local BedCatRules = {}

BedCatRules.FLAG = "bedCat"
BedCatRules.REMOTE = "RequestBedCat"
BedCatRules.ATTRIBUTE = "BedCat" -- Player attribute: the cat on the bed, nil for Suds or while the switch is off
BedCatRules.DEFAULT = SudsRules.NAME

BedCatRules.PERKS =
	table.freeze({ "tips", "patience", "speed", "rarer", "helperSpeed" }) :: { string }
BedCatRules.SHARES = table.freeze({
	Common = 0.02,
	Uncommon = 0.03,
	Rare = 0.04,
	Epic = 0.06,
	Legendary = 0.08,
	Special = 0.08,
}) :: { [string]: number }

-- The cat `raw` (a save's or an attribute's value) names, or nil for Suds and for anything that is no cat here.
function BedCatRules.clean(raw: unknown): string?
	if type(raw) == "string" and CatRules.rarityOf(raw) ~= nil then
		return raw
	end
	return nil
end

-- What `cat` gives on the bed: a perk and its share, or nil and 0 for Suds.
function BedCatRules.perkOf(cat: string?): (string?, number)
	local rarity = if cat then CatRules.rarityOf(cat) else nil
	if cat == nil or rarity == nil then
		return nil, 0
	end
	local names = if rarity == CatRules.SPECIAL
		then CatRules.specialsFor(true)
		else CatRules.rosterFor(true, true, true)[rarity]
	local place = table.find(names, cat) or 1
	return BedCatRules.PERKS[(place - 1) % #BedCatRules.PERKS + 1], BedCatRules.SHARES[rarity] or 0
end

-- `perks` with the bonus of the cat `raw` names added; `perks` itself when there is none.
function BedCatRules.add(perks: PerkRules.Perks?, raw: unknown): PerkRules.Perks?
	local perk, share = BedCatRules.perkOf(BedCatRules.clean(raw))
	if perk == nil then
		return perks
	end
	local out = table.clone(perks or PerkRules.none())
	local into = out :: any
	into[perk] += share
	return out
end

-- The bonus in words: "+4% patience", or "" for Suds.
function BedCatRules.line(cat: string?): string
	local perk, share = BedCatRules.perkOf(cat)
	if perk == nil then
		return ""
	end
	return `+{math.floor(share * 100 + 0.5)}% {PerkRules.SAY[perk]}`
end

-- Whether the swap is open: the switch is on and the Main Quests are behind the player, so nothing new shows in a
-- first session. `at` is the guide's place (save.guide.at or GuideRules.AT_ATTRIBUTE). With the guide off, always.
function BedCatRules.open(at: unknown, isOn: (flag: string) -> boolean): boolean
	if not isOn(BedCatRules.FLAG) then
		return false
	end
	if not isOn(GuideRules.FLAG) then
		return true
	end
	if type(at) ~= "number" or at ~= at then
		return false
	end
	local list, base = GuideRules.listAt(at)
	return at - base > #list
end

-- Whether `cat` may be put on the bed with the stamps in `index`: Suds always, any other cat once it was washed.
function BedCatRules.may(cat: string, index: { [string]: IndexRules.Entry }): boolean
	if cat == BedCatRules.DEFAULT then
		return true
	end
	local entry = index[cat]
	return CatRules.rarityOf(cat) ~= nil and entry ~= nil and entry.washed
end

return table.freeze(BedCatRules)
