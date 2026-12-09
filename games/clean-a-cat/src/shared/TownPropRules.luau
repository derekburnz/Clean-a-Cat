--!strict
-- TownPropRules: what stands on Bubble Square and how customers come into town on the ring (issue 2127, follow up of
-- the town map, issue 2047; spec docs/design/clean-a-cat/features/town-map.md). Only while the ring is the placed
-- layout (SpaLayout.ring, switch townRing, held in dev).
--
-- Stations: each station's prop (Model-Agent's) stands at the town's Attachment Spot_<station>, its pivot on the spot
-- and its front (-Z) facing the fountain, each behind its own switch; TownMapService places them. A prop whose model
-- is not in ReplicatedStorage.Assets is left out with a warning. The props are looks only: what each station does
-- comes with its own issue (leaderboards 2049, stall 2050, booth 2051).
-- (issue 2376) A prop with `block` also gets one invisible box that players bump into (BLOCK_NAME), `size` studs
-- with its middle `at` studs from the prop's pivot, so nobody stands inside a prop whose parts let them through. A
-- prop with `offMap` has no pin or trip on the town map card (its spot is not one of TownMapRules.STATIONS).
-- (issue 2415) A prop with `swap` stands `swap.asset` instead of `asset` while `swap.flag` is on (TownPropRules.assetOf):
-- the leaderboards' four board row while topSupporters is on, so the Top Supporters list has board 4. TownMapService
-- marks each placed prop with the asset it is (ASSET_ATTRIBUTE) and swaps it when the wanted asset changes.
--
-- Paths: the town has a garden path between each pair of spas, from the map's edge (PathIn<k>) to the ring in front
-- of the spas (PathJoin<k>). A new customer starts PATH_LEAD studs up the path nearest their spa's pavement, walks
-- to its end, along the ring to the pavement and on to their place (WalkRules.route; FigureService). Pure, so
-- tests/specs/TownPropRules.spec.luau covers it.
local TownPropRules = {}

export type Block = { size: Vector3, at: Vector3 }
export type Swap = { flag: string, asset: string }
export type Prop = {
	station: string,
	asset: string,
	flag: string,
	needs: string?,
	block: Block?,
	offMap: boolean?,
	swap: Swap?,
}

TownPropRules.FOLDER = "Stations" -- Workspace.SpaPlots.Town.Stations
TownPropRules.NAME_PREFIX = "Town" -- each prop is named Town<station>, so nothing that finds a stand by its
-- model's name in a spa (the gift stand's glow, the street's board and code stall) takes it for its own
TownPropRules.SPOT_PREFIX = "Spot_" -- as TownMapRules.SPOT_PREFIX
TownPropRules.BLOCK_NAME = "Blocker" -- the invisible box a prop with `block` gets
TownPropRules.ASSET_ATTRIBUTE = "TownAsset" -- on each placed prop: the asset it was cloned from
TownPropRules.PROPS = table.freeze({
	table.freeze({
		station = "Leaderboards",
		asset = "CleanACat_Prop_Leaderboards",
		flag = "townBoards",
		-- (issue 2415) four boards while Top Supporters is on: board 4 (Ranks "Supporters") is its list
		swap = table.freeze({ flag = "topSupporters", asset = "CleanACat_Prop_LeaderboardsWide" }),
	} :: Prop),
	table.freeze({ station = "Stall", asset = "CleanACat_Prop_TravelStall", flag = "townStall" }),
	table.freeze({
		station = "EventBooth",
		asset = "CleanACat_Prop_EventBooth",
		flag = "eventBooth",
	}),
	table.freeze({ station = "Codes", asset = "CleanACat_Prop_CodeStall", flag = "codeStall" }),
	table.freeze({ station = "Board", asset = "CleanACat_Prop_IdeasBoard", flag = "streetBoard" }),
	-- (issues 2185 and 2232) Model-Agent's red feedback mailbox at the town's Spot_Feedback
	table.freeze({
		station = "Feedback",
		asset = "CleanACat_Prop_FeedbackMailbox",
		flag = "feedbackMailbox",
		needs = "feedback",
	}),
	-- (issue 2376) Model-Agent's advent board (issue 2343) at the town's Spot_Advent, while the advent calendar is
	-- offered; AdventBoardController swings each player's opened doors and draws its ring. Its parts let players
	-- through, so one box the size of the board (not the presents in front) stops them.
	table.freeze({
		station = "Advent",
		asset = "CleanACat_Prop_AdventBoard",
		flag = "advent",
		needs = "christmasEvent",
		block = table.freeze({ size = Vector3.new(11.6, 18, 3.4), at = Vector3.new(0, 9, 0.65) }),
		offMap = true,
	}),
	-- (issue 2341) Model-Agent's group reward stand (issue 2340) at the town's Spot_Gift (GroupStandRules); it has its
	-- own invisible barrier. No map pin yet: the map's pins and trips stand whether or not a stand is on.
	table.freeze({
		station = "Gift",
		asset = "CleanACat_Prop_GroupStand",
		flag = "groupStand",
		needs = "giftStand",
		offMap = true,
	}),
}) :: { Prop }
-- The frame of `station`'s spot: the town's Spot_<station> from `find` (name to world frame), nil when it has none.
-- Townsfolk that have a Winter model (Model-Agent's CleanACat_NPC_Townsfolk_<Name>Winter), issue 2364.
TownPropRules.WINTER_TOWNSFOLK = table.freeze({ "Bea", "Mo", "Pip", "Theo" })

-- The townsfolk look to draw: `look` with "Winter" on the end while the winter town stands (Workspace TownWinterOn)
-- and that look has a Winter model, else `look` itself. Special visitors keep their own look.
function TownPropRules.winterLook(look: string, winter: boolean): string
	if winter and table.find(TownPropRules.WINTER_TOWNSFOLK, look) then
		return look .. "Winter"
	end
	return look
end

function TownPropRules.spotFrame(station: string, find: (string) -> CFrame?): CFrame?
	return find(TownPropRules.SPOT_PREFIX .. station)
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

-- The asset `prop` should stand as now: its swap's while the swap's switch is on, else its own.
function TownPropRules.assetOf(prop: Prop, isOn: (string) -> boolean): string
	local swap = prop.swap
	if swap and isOn(swap.flag) then
		return swap.asset
	end
	return prop.asset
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
