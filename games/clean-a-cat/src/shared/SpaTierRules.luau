--!strict
-- SpaTierRules: the spa grows in tiers (switch spaTiers, issue 1989; Design-Agent's numbers on the issue, 2026-12-07).
-- Derek on dev, 2026-12-07: "after every couple upgrades for example can do tubs 2->3 and waiting chairs 1 upgrade
-- then can 'tier up spa with coins' and that expands it making it bigger and look better on the outside (make
-- sections of upgrades linear progression) that way players who join can look over and be like wow his spa is much
-- better I want to get there" and "instead of showing locked behind an upgrade can show locked behind a tier".
--
-- With the switch on (it needs buildLines):
--   * the builds come in sections, one a tier. A spa starts at tier 1;
--   * a tier up is one build (TIERS: SpaTier2, SpaTier3). It needs every build of its list and costs coins and time;
--   * a tier up is the only thing that opens the next section: a build of a later section is refused until the spa
--     has its tier (opensAt), and its row is dark with a badge showing that tier, not another build's picture;
--   * inside a line a step still needs the step before it;
--   * the plot's show pieces (Model-Agent's child Models named ..._Show_Tier<n>_...) stand from their tier on, and
--     a piece named ..._Show_TierOnly<n>_... stands at that tier alone (a front that the next tier's front replaces).
-- Nothing random, no Robux. A tier is not saved by itself: it is read from the tier ups a save has built.
-- It requires only BuildLineRules (which requires nothing), so BuildRules can read it; pure, so
-- tests/specs/SpaTierRules.spec.luau covers it.
local BuildLineRules = require(script.Parent:WaitForChild("BuildLineRules"))

local SpaTierRules = {}

SpaTierRules.FLAG = "spaTiers"
SpaTierRules.FREE_FLAG = "spaTiersFree" -- (issue 3420) the tier ups cost nothing; every piece must still be built
SpaTierRules.FIRST = 1

export type Tier = {
	tier: number, -- the tier the spa has once this is built
	id: string, -- its BuildRules id
	name: string,
	needs: { string }, -- every one of these builds first; the section's tub leads (BuildRules.shown reads it)
	price: number, -- coins
	seconds: number, -- build time
}

-- In order: each tier up needs the one before it.
SpaTierRules.TIERS = table.freeze({
	table.freeze({
		tier = 2,
		id = "SpaTier2",
		name = "Spa Tier 2",
		needs = table.freeze({ "SecondTub", "Counter1", "WaitSeats1" }),
		price = 2500,
		seconds = 5 * 60,
	}),
	table.freeze({
		tier = 3,
		id = "SpaTier3",
		name = "Spa Tier 3",
		needs = table.freeze({ "ThirdTub", "Counter2", "WaitSeats2", "BrushTable" }),
		price = 20000,
		seconds = 3600,
	}),
}) :: { Tier }

SpaTierRules.MAX = SpaTierRules.FIRST + #SpaTierRules.TIERS

-- (switch spaEarly, issue 4765; docs/design/clean-a-cat/features/main-quest-ten.md) Spa Tier 2 as the one big unlock of
-- the first session: it needs the Second Tub alone and costs 250 coins. The Wood Counter and the Waiting Chairs stay
-- tier 1 builds at their own prices, and Spa Tier 3 still leads through both. BuildRules gives the Cat Hotel its lower
-- price with the same switch.
SpaTierRules.EARLY_FLAG = "spaEarly"
SpaTierRules.EARLY = table.freeze({
	tier = 2,
	id = "SpaTier2",
	name = "Spa Tier 2",
	needs = table.freeze({ "SecondTub" }),
	price = 250,
	seconds = 5 * 60,
}) :: Tier

local upOf: { [string]: Tier } = {}
local sectionOf: { [string]: number } = {} -- a tier up's needs sit in the section before it
for _, up in SpaTierRules.TIERS do
	upOf[up.id] = up
	for _, need in up.needs do
		sectionOf[need] = up.tier - 1
	end
end

-- The tier up that build `id` is, or nil for any other build.
function SpaTierRules.up(id: string): Tier?
	return upOf[id]
end

-- The tier up `up` as the switches `isOn` make it: under spaEarly, Spa Tier 2 with its lower price and shorter list.
function SpaTierRules.now(up: Tier, isOn: ((flag: string) -> boolean)?): Tier
	if up.id == SpaTierRules.EARLY.id and isOn and isOn(SpaTierRules.EARLY_FLAG) then
		return SpaTierRules.EARLY
	end
	return up
end

-- The spa's tier with `built` (a save's stations): 1, and one more for each tier up built in order. A tier up built
-- with the one before it missing does not count, so a tier never skips.
function SpaTierRules.tier(built: { [string]: boolean }): number
	local tier = SpaTierRules.FIRST
	for _, up in SpaTierRules.TIERS do
		if not built[up.id] then
			break
		end
		tier = up.tier
	end
	return tier
end

-- The tier up after `tier`, or nil at the last tier.
function SpaTierRules.next(tier: number): Tier?
	for _, up in SpaTierRules.TIERS do
		if up.tier == tier + 1 then
			return up
		end
	end
	return nil
end

-- The tier the spa must have before build `id` can start:
--   * a tier up: the tier before it;
--   * a build a tier up needs: that tier up's section (the tier before it);
--   * a step of a line with tiers of its own (BuildLineRules `tiers`: the Tub look): that tier;
--   * any other step of a line: its place on the line, never before its row opens (a row that opened behind a build
--     opens one tier after that build's), and never past the last tier;
--   * a room: its tub's tier (Design-Agent, 2026-12-07: the Cat Hotel at tier 2, "the hotel is part of the launch
--     loop, so 20,000 coins is too late"; the Garden at tier 3);
--   * anything else: tier 1.
function SpaTierRules.opensAt(id: string): number
	local up = upOf[id]
	if up then
		return up.tier - 1
	end
	local section = sectionOf[id]
	if section then
		return section
	end
	local line, step = BuildLineRules.lineOf(id)
	if line and step then
		local own = line.tiers
		if own and own[step] then
			return math.clamp(own[step], SpaTierRules.FIRST, SpaTierRules.MAX)
		end
		local opens = line.opens
		local row = if opens
			then math.min(SpaTierRules.opensAt(opens) + 1, SpaTierRules.MAX)
			else SpaTierRules.FIRST
		return math.max(row, math.min(step, SpaTierRules.MAX))
	end
	local tub = BuildLineRules.ROOMS[id]
	if tub then
		return SpaTierRules.opensAt(tub)
	end
	return SpaTierRules.FIRST
end

-- What tier up `up` still waits for with `built`: its needs that are in the game (`inGame`) and not built, in the
-- list's order. A need that is not in the game is skipped, so a tier is never locked behind something nobody can
-- build.
function SpaTierRules.missing(
	up: Tier,
	built: { [string]: boolean },
	inGame: (id: string) -> boolean
): { string }
	local out: { string } = {}
	for _, need in up.needs do
		if inGame(need) and not built[need] then
			table.insert(out, need)
		end
	end
	return out
end

-- The tiers a plot piece called `name` stands at, first and last, or nil for any other piece. Model-Agent's
-- ..._Show_Tier<n>_... child Models stand from tier n on (no last tier: math.huge); ..._Show_TierOnly<n>_... at tier
-- n alone.
function SpaTierRules.showTiers(name: string): (number?, number?)
	local only = string.match(name, "_Show_TierOnly(%d+)_")
	local found = only or string.match(name, "_Show_Tier(%d+)_")
	local tier = if found then tonumber(found) else nil
	if tier == nil or tier < SpaTierRules.FIRST or tier ~= math.floor(tier) then
		return nil, nil
	end
	return tier, if only then tier else math.huge
end

-- Whether a show piece that stands from tier `first` to tier `last` stands in a spa of `tier`. A tier that is not a
-- number shows everything.
function SpaTierRules.pieceShown(first: number, last: number, tier: number?): boolean
	if tier == nil or tier ~= tier then
		return true
	end
	return first <= tier and tier <= last
end

return table.freeze(SpaTierRules)
