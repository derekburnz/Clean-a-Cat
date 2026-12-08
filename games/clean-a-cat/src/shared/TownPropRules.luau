--!strict
-- TownPropRules: what stands on Bubble Square and how customers come into town on the ring (issue 2127, follow up of
-- the town map, issue 2047; spec docs/design/clean-a-cat/features/town-map.md). Only while the ring is the placed
-- layout (SpaLayout.ring, switch townRing, held in dev).
--
-- Stations: each station's prop (Model-Agent's) stands at the town's Attachment Spot_<station>, its pivot on the spot
-- and its front (-Z) facing the fountain, each behind its own switch; TownMapService places them. A prop whose model
-- is not in ReplicatedStorage.Assets is left out with a warning. The props are looks only: what each station does
-- comes with its own issue (leaderboards 2049, stall 2050, booth 2051).
--
-- Paths: the town has a garden path between each pair of spas, from the map's edge (PathIn<k>) to the ring in front
-- of the spas (PathJoin<k>). A new customer starts PATH_LEAD studs up the path nearest their spa's pavement, walks
-- to its end, along the ring to the pavement and on to their place (WalkRules.route; FigureService). Pure, so
-- tests/specs/TownPropRules.spec.luau covers it.
local TownPropRules = {}

export type Prop = { station: string, asset: string, flag: string, needs: string? }

TownPropRules.FOLDER = "Stations" -- Workspace.SpaPlots.Town.Stations
TownPropRules.NAME_PREFIX = "Town" -- each prop is named Town<station>, so nothing that finds a stand by its
-- model's name in a spa (the gift stand's glow, the street's board and code stall) takes it for its own
TownPropRules.SPOT_PREFIX = "Spot_" -- as TownMapRules.SPOT_PREFIX
TownPropRules.PROPS = table.freeze({
	table.freeze({
		station = "Leaderboards",
		asset = "CleanACat_Prop_Leaderboards",
		flag = "townBoards",
	}),
	table.freeze({ station = "Stall", asset = "CleanACat_Prop_TravelStall", flag = "townStall" }),
	table.freeze({
		station = "EventBooth",
		asset = "CleanACat_Prop_EventBooth",
		flag = "eventBooth",
	}),
	table.freeze({ station = "Codes", asset = "CleanACat_Prop_CodeStall", flag = "codeStall" }),
	table.freeze({ station = "Board", asset = "CleanACat_Prop_IdeasBoard", flag = "streetBoard" }),
	table.freeze({ station = "Gift", asset = "CleanACat_Prop_GiftStand", flag = "townGift" }), -- issue 2175
	-- (issue 2185) the feedback mailbox; Model-Agent's stand until a red mailbox model lands
	table.freeze({
		station = "Feedback",
		asset = "CleanACat_Prop_FeedbackStand",
		flag = "feedbackMailbox",
		needs = "feedback",
	}),
}) :: { Prop }
-- A station whose town model has no Spot_<station> Attachment yet stands INWARD studs toward the fountain from
-- another station's spot (same facing), so it needs no change to the town model; a Spot_<station> added later wins.
TownPropRules.FALLBACK = table.freeze({
	Feedback = table.freeze({ from = "Stall", inward = 22 }),
}) :: { [string]: { from: string, inward: number } }

-- The frame of `station`'s spot: its own Spot_<station> from `find` (name to world frame), else the fallback's.
function TownPropRules.spotFrame(station: string, find: (string) -> CFrame?): CFrame?
	local own = find(TownPropRules.SPOT_PREFIX .. station)
	if own then
		return own
	end
	local fallback = TownPropRules.FALLBACK[station]
	local base = if fallback then find(TownPropRules.SPOT_PREFIX .. fallback.from) else nil
	if fallback == nil or base == nil then
		return nil
	end
	return base * CFrame.new(0, 0, -fallback.inward) -- toward the fountain (-Z)
end

-- The props that stand now: none off the ring, else each whose switch is on.
function TownPropRules.wanted(ring: boolean, isOn: (string) -> boolean): { Prop }
	local out: { Prop } = {}
	if not ring then
		return out
	end
	for _, prop in TownPropRules.PROPS do
		if isOn(prop.flag) and (prop.needs == nil or isOn(prop.needs)) then
			table.insert(out, prop)
		end
	end
	return out
end

TownPropRules.PATH_IN_PREFIX = "PathIn"
TownPropRules.PATH_JOIN_PREFIX = "PathJoin"
TownPropRules.PATHS = 6 -- one between each pair of spas
-- Studs up the path from its end that a new customer starts: far enough to be seen coming out of the trees, short
-- enough that the walk to the spa stays a few seconds more than the street's.
TownPropRules.PATH_LEAD = 16

-- Where a new customer for the pavement `kerb` starts and the path end they walk to, from the paths' ends `joins`
-- and outer ends `ins` (by path number): up the path whose end is nearest `kerb`, at the kerb's height. Nil when no
-- path has both ends.
function TownPropRules.entry(
	kerb: Vector3,
	joins: { [number]: Vector3 },
	ins: { [number]: Vector3 }
): (Vector3?, Vector3?)
	local best: number? = nil
	local bestDistance = math.huge
	for k = 1, TownPropRules.PATHS do
		local join: Vector3? = joins[k]
		local outer: Vector3? = ins[k]
		if join == nil or outer == nil then
			continue
		end
		local distance = Vector3.new(join.X - kerb.X, 0, join.Z - kerb.Z).Magnitude
		if distance < bestDistance then
			best, bestDistance = k, distance
		end
	end
	if best == nil then
		return nil, nil
	end
	local join = joins[best]
	local outward = Vector3.new(ins[best].X - join.X, 0, ins[best].Z - join.Z)
	local level = Vector3.new(join.X, kerb.Y, join.Z)
	if outward.Magnitude < 1e-3 then
		return level, level
	end
	local lead = math.min(TownPropRules.PATH_LEAD, outward.Magnitude)
	return level + outward.Unit * lead, level
end

return table.freeze(TownPropRules)
