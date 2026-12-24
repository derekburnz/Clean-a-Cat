--!strict
-- SupplyViewRules: what the Supplies window shows (issue 1616, the UI half of spa supplies; switch spaSupplies, off by
-- default). Gameplay's SupplyRules holds the items, prices and the save; this turns them into pictures, counts, pack
-- lines and the Catnip Bubble Bomb's chances. Pure, so tests/specs/SupplyViewRules.spec.luau covers it.
--
--   SupplyViewRules.PICTURES[item]          the item's picture (an Icons name), so a child who cannot read knows it
--   SupplyViewRules.count(uses)             "x7"
--   SupplyViewRules.widestCount(held, items) the count with the most letters among these items' counts, so the
--                                           window can give every row's count one column (supplyCountByUse)
--   SupplyViewRules.pack(item)              "10 for 120", or nil for an item that is not sold (the Silk Ribbon)
--   SupplyViewRules.bombOdds(chances)       the bomb's split among Rare and rarer at these customer chances, in
--                                           tenths of a percent that add to 100: { { rarity, percent } }
--
-- The bomb brings a cat of a random rarity, so its chances show before a pack is bought (rule 9's spirit: coins are
-- not sold for Robux today, but 2x Coins is a paid pass). Every number comes from CatRules.chancesAt, the same roll
-- the server uses (SpaService).

local CatRules = require(script.Parent:WaitForChild("CatRules"))
local SupplyRules = require(script.Parent:WaitForChild("SupplyRules"))

local SupplyViewRules = {}

SupplyViewRules.WINDOW = "Supplies"
-- Switch supplyCountByUse (issue 4203): the held count stands right beside the Use button (UI/SupplyWindow).
SupplyViewRules.COUNT_FLAG = "supplyCountByUse"

local PICTURES: { [string]: string } = {
	BubbleShampoo = "SupplyShampoo",
	SpeedySoap = "SupplySoap",
	SilkRibbon = "SupplyRibbon",
	CatnipBomb = "SupplyBomb",
}
SupplyViewRules.PICTURES = table.freeze(PICTURES)

function SupplyViewRules.count(uses: number): string
	return `x{math.max(0, math.floor(uses))}`
end

function SupplyViewRules.widestCount(held: { [string]: number }, items: { string }): string
	local widest = SupplyViewRules.count(0)
	for _, item in items do
		local say = SupplyViewRules.count(held[item] or 0)
		if #say > #widest then
			widest = say
		end
	end
	return widest
end

function SupplyViewRules.pack(item: string, big: boolean?): string?
	local info = SupplyRules.info(item, big)
	if info == nil or info.pack == nil or info.price == nil then
		return nil
	end
	return `{info.pack} for {info.price}`
end

export type Odd = { rarity: string, percent: number }

function SupplyViewRules.bombOdds(chances: { [string]: number }): { Odd }
	local from = table.find(CatRules.RARITIES, SupplyRules.BOMB_FROM) or 1
	local total = 0
	for index = from, #CatRules.RARITIES do
		total += math.max(0, chances[CatRules.RARITIES[index]] or 0)
	end
	local out: { Odd } = {}
	if total <= 0 then
		return out
	end
	local left = 1000 -- tenths of a percent
	local last: Odd? = nil
	for index = from, #CatRules.RARITIES do
		local rarity = CatRules.RARITIES[index]
		local chance = math.max(0, chances[rarity] or 0)
		if chance > 0 then
			local tenths = math.floor(chance / total * 1000 + 0.5)
			local odd: Odd = { rarity = rarity, percent = tenths / 10 }
			table.insert(out, odd)
			left -= tenths
			last = odd
		end
	end
	-- rounding: the last one takes what is left, so the shown chances add to exactly 100
	if last then
		last.percent = math.floor((last.percent * 10 + left) + 0.5) / 10
	end
	return out
end

-- "70%" or "2.5%": whole numbers without a point.
function SupplyViewRules.percent(value: number): string
	if value == math.floor(value) then
		return `{value}%`
	end
	return string.format("%.1f%%", value)
end

return SupplyViewRules
