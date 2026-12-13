--!strict
-- LatePayRules: late upgrades pay what their cards say (issue 2975; spec docs/design/clean-a-cat/features/
-- late-upgrade-pay.md, calls 1 and 2). Pure, so tests/specs/LatePayRules.spec.luau covers it; SpaService pays.
--   boostWholeWash  the coin boost (Build catalogue pay, the Winter Bells wash coins buffs) multiplies the whole wash
--                   line, base + speed + early + dirt, rounded once, instead of the flat base only. The bow, tip, tub
--                   bonus, supplies, day event and friends stay unboosted. The extra goes on the base line.
--   tipFloor        the tip from the Build catalogue's perks (BuildRules.cataloguePerks: Counter, decor, waiting
--                   seats, towel rack) is at least 1 coin for each full 10% of it; pet, pass and Index tip boosts
--                   keep the plain rule. Never less than today's tip.
local LatePayRules = {}

LatePayRules.WHOLE_FLAG = "boostWholeWash"
LatePayRules.TIP_FLAG = "tipFloor"

local function round(x: number): number
	return math.floor(x + 0.5)
end

-- The base line's coins so that base + speed + early + dirt is the whole line boosted by `boost`, rounded once.
-- `lines` are the recap's other wash lines (nil or missing ones count 0). Never under today's boosted base.
function LatePayRules.wholeBase(
	base: number,
	lines: { speed: number?, early: number?, dirt: number? }?,
	boost: number
): number
	local today = round(base * (1 + boost))
	if boost <= 0 then
		return today
	end
	local rest = if lines then (lines.speed or 0) + (lines.early or 0) + (lines.dirt or 0) else 0
	return math.max(today, round((base + rest) * (1 + boost)) - rest)
end

-- The tip with `other` (pet, pass, Index) and `build` (the Build catalogue's perks) boosts. With `floor` (tipFloor)
-- the build part pays at least 1 coin for each full 10% of it.
function LatePayRules.tip(tip: number, other: number, build: number, floor: boolean): number
	local today = round(tip * (1 + other + build))
	if not floor or build <= 0 then
		return today
	end
	local floored = round(tip * (1 + other)) + math.floor(build * 10 + 1e-6)
	return math.max(today, floored)
end

return LatePayRules
