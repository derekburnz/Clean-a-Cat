--!strict
-- RollRules: the pet roll's strip of cards (switch petRoll, issue 1246). Derek, 2026-11-29: "add animations /vfx for
-- opening pets like a side scrolling roll and landing on the one you get".
--
-- The server has already picked the pet when the strip starts; the strip only shows it. The rules keep it honest and
-- kind for a young audience (monetization-policy: no near-miss teasing on a roll):
--   - the cards before and after are drawn from the crate's own chance list (CrateRules.odds), so the strip shows
--     the real mix, never a strip stuffed with rare pets;
--   - the CALM cards either side of the landing card are never rarer than the pet won, so the strip never slows past
--     a rarer pet just before it stops, nor stops just short of one;
--   - it lasts SECONDS whatever the pet: no longer build-up for a rare one.
-- Pure, so tests/specs/RollRules.spec.luau covers it.
local CatRules = require(script.Parent:WaitForChild("CatRules"))
local CrateRules = require(script.Parent:WaitForChild("CrateRules"))

local RollRules = {}

RollRules.FLAG = "petRoll"
RollRules.CARDS = 30 -- cards on the strip
RollRules.LAND = 26 -- the card it stops on (a few still to its right)
RollRules.CALM = 4 -- cards either side of the landing card that are never rarer than the pet won
RollRules.SECONDS = 2.4 -- the whole roll, the same for every pet

local function rank(rarity: string?): number
	return if rarity then table.find(CatRules.RARITIES, rarity) or 1 else 1
end

-- One pet from `odds` by its percent, using `roll` (0 to 1), from only those no rarer than `cap` when given.
local function pick(odds: { CrateRules.Odds }, roll: number, cap: number?): string?
	local total = 0
	for _, entry in odds do
		if cap == nil or rank(entry.rarity) <= cap then
			total += entry.percent
		end
	end
	if total <= 0 then
		return nil
	end
	local at = roll * total
	local last: string? = nil
	for _, entry in odds do
		if cap == nil or rank(entry.rarity) <= cap then
			last = entry.pet
			at -= entry.percent
			if at <= 0 then
				return entry.pet
			end
		end
	end
	return last
end

-- The strip for crate `kind` that lands on pet `won`: CARDS pet names, `won` at LAND. `random()` gives 0 to 1.
function RollRules.strip(kind: string, won: string, random: () -> number): { string }
	local odds = CrateRules.odds(kind)
	local cap = rank(CrateRules.rarityOf(won))
	local out: { string } = {}
	for index = 1, RollRules.CARDS do
		if index == RollRules.LAND then
			table.insert(out, won)
		else
			local near = math.abs(index - RollRules.LAND) <= RollRules.CALM
			table.insert(out, pick(odds, random(), if near then cap else nil) or won)
		end
	end
	return out
end

-- How far along the strip the roll is at `t` seconds, 0 to 1: fast at first, easing out to a stop at SECONDS.
function RollRules.at(t: number): number
	local share = math.clamp(t / RollRules.SECONDS, 0, 1)
	return 1 - (1 - share) ^ 3
end

-- Whether this opening may be skipped: never the player's first (they see the whole roll once), always after.
-- The pets to count as owned before this roll: the count at join (nil, not heard yet: treat as one, so a slow
-- message never locks the skip) or the rolls already played this session, whichever is more.
function RollRules.before(join: number?, rolled: number): number
	return math.max(join or 1, rolled)
end

function RollRules.canSkip(opened: number): boolean
	return opened >= 1
end

return table.freeze(RollRules)
