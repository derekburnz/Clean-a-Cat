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
-- (issue 4054) A swap may carry a newer swap, `over`, that takes its place while both switches are on: the free pet
-- sign (freePetSign) over the free pet stand (freePetStand).
--
-- (stationLayout, issue 2567, Derek 2026-12-09: "Certain stations are a little too close together ... the bubble is not
-- inside the station for one, and also make it clear what they actually are. Can use writing up top") with the switch
-- on: the mailbox and the advent board leave their squeezed spots for their own (SPREAD: turned from a gap station's
-- spot round the fountain onto a spa's bearing, nearer the fountain, so nothing stands in the spas' walk out); each
-- station's walk-up ring is centred on the station and circles it (bodyOf: the solid part of the model, ringRadius);
-- every prop gets the invisible box players bump into (its body, unless it has `block` or its own barrier); and a
-- short name floats over each (TITLES, UI/StationTitle).
--
-- (standsAside, issue 3307, Derek 2026-12-16: "advent calendar is a little too much in the walkway ... the feedback
-- stand should move also its in the path walkway") with that switch on too, the two stand at their ASIDE spots: off
-- the spa walk lines (where SPREAD put them, on the paw stripes of spa 3 and spa 4), on the outer paving beside the
-- walk, 15 degrees from their neighbour station.
--
-- (ringFront, issue 3527, Derek 2026-12-17: "make the symbols in the circles can move stations around and make them
-- bigger if needed") with that switch on too, a stand's ring no longer circles it: it lies on the paving in front of
-- the body (FRONT_GAP studs clear of its front, frontOffset), FRONT_RADIUS round, with the stand's picture in its
-- middle. Circling the stand, the picture had to lie in the strip between the body's front and the rim, so it sat on
-- the rim or past it (more so once WalkUpRules.apart shrank a ring after its picture was placed).
-- A ring in front reaches further toward the fountain, so a gap that holds two stands cannot keep both rings off the
-- spa walks (each 20 studs wide, its middle on a spa's bearing): the mailbox's ring came 6 studs from a walk's middle
-- and opened the Send feedback card on a player walking past (Review-QA, PR 3533). So with ringFront the stands stand at
-- FRONT_SPOTS: the mailbox goes beside the Ideas Board (the only other gap with no ring of its own), the board turned
-- the other way, and the advent board and the Event Booth share their gap evenly. Every ring's rim then stays at
-- least 10.5 studs from a walk's middle, 1 stud clear of every other ring and of every body (topdown town.py).
--
-- (ringBack, issue 3598, Derek 2026-12-19: "lots of the station circles are just creeping onto the middle road can move
-- stations back and their circles with them a little bit if needed") with that switch on too, a ringed stand stands at
-- BACK_SPOTS: as far back as the paving lets it (its back corners within BACK_LIMIT, on the pink kerb and under the
-- winter lights that start at radius 59.5), its ring BACK_GAP clear of its front and no bigger than BACK_RINGS, so the
-- ring's inner rim stays ROAD_EDGE or more from the fountain, off the tan road round it (radius 26 to 41.7). In front
-- of their stands the rings reached radius 35 to 40. The free pet stand (Gift) steps back too, but only as the new
-- stand (freePetStand, issue 3600; BACK_ONLY, stepsBack): the group stand before it keeps its spot.
--
-- Paths: the town has a garden path between each pair of spas, from the map's edge (PathIn<k>) to the ring in front
-- of the spas (PathJoin<k>). A new customer starts PATH_LEAD studs up the path nearest their spa's pavement, walks
-- to its end, along the ring to the pavement and on to their place (WalkRules.route; FigureService). Pure, so
-- tests/specs/TownPropRules.spec.luau covers it.
local TownPropRules = {}

export type Block = { size: Vector3, at: Vector3 }
export type Swap = { flag: string, asset: string, over: Swap? }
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
TownPropRules.LAYOUT_FLAG = "stationLayout"
TownPropRules.LAYOUT_ATTRIBUTE = "TownLayout" -- on each placed prop: whether it was placed with stationLayout on
TownPropRules.ASIDE_FLAG = "standsAside"
TownPropRules.ASIDE_ATTRIBUTE = "TownAside" -- on each placed prop: whether it was placed with standsAside on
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
	-- own invisible barrier. (issue 2403) Its pin and trip on the town map show while it stands (TownMapRules.shown).
	-- (freePetStand, issue 3600) The new free pet stand in its place: a gift crate the pets pop out of
	-- (FreePetShowRules); its own barrier too.
	table.freeze({
		station = "Gift",
		asset = "CleanACat_Prop_GroupStand",
		flag = "groupStand",
		needs = "giftStand",
		-- (freePetSign, issue 4054) and over that the free pet sign: one giant gift crate whose front is a board
		-- the game draws the reward on (FreePetSignRules), the pets still popping out of its top.
		swap = table.freeze({
			flag = "freePetStand",
			asset = "CleanACat_Prop_FreePetStand",
			over = table.freeze({ flag = "freePetSign", asset = "CleanACat_Prop_FreePetSign" }),
		}),
	}),
}) :: { Prop }
-- (stationLayout) Stations that move off their own Spot_: `from` a gap station's spot, turned `turn` degrees round the
-- fountain (the town map's bearing: -30 is half a gap clockwise, onto the next spa's bearing) and `radius` studs out.
-- The mailbox stood 15 degrees from the Stall and the advent board 16 from the Event Booth (both rings touched); on
-- the spa bearings at 36 studs each is about 27 studs from its two neighbours.
export type Spread = { from: string, turn: number, radius: number }
TownPropRules.SPREAD = table.freeze({
	Feedback = table.freeze({ from = "Stall", turn = -30, radius = 36 }),
	Advent = table.freeze({ from = "EventBooth", turn = -30, radius = 36 }),
}) :: { [string]: Spread }
-- (standsAside, issue 3307) The same two, off the walks: a spa walk is 20 studs wide and its paw stripe runs on over
-- the square to the ring road, so a prop 36 studs out on a spa's bearing stood in the middle of the way to the
-- fountain. Half a gap is about 28 studs of paving from a walk's middle to a station's, too little for the 11 stud
-- board to clear both, so each stands about 15 degrees from its neighbour station, as far out as the paving and the winter
-- lights over its edge (radius 59.5 up, 6.4 studs high) let the 18 stud tall board and the mailbox's snow go: the
-- board's body starts 9 studs from the walk's middle and the mailbox's 11, 4 and 6 studs from the neighbour's body.
-- Their rings and their neighbours' come within a stud of each other; WalkUpRules.apart trims any that touch.
TownPropRules.ASIDE = table.freeze({
	Feedback = table.freeze({ from = "Stall", turn = -15, radius = 54 }),
	Advent = table.freeze({ from = "EventBooth", turn = -14.5, radius = 57 }),
}) :: { [string]: Spread }
-- Two spots straight across the fountain from each other: their middle is the fountain.
TownPropRules.ACROSS = table.freeze({ "Stall", "Board" }) :: { string }

-- (stationLayout) The solid part of each asset, in its pivot's frame (Model-Agent's models, measured without their
-- roofs, signs and floor circles): `size` and its middle `at`. `bump` false: the model has its own barrier.
export type Body = { size: Vector3, at: Vector3, bump: boolean }
local function body(x: number, y: number, z: number, atX: number, atZ: number, bump: boolean?): Body
	local made: Body = {
		size = Vector3.new(x, y, z),
		at = Vector3.new(atX, y / 2, atZ),
		bump = bump ~= false,
	}
	return made
end
TownPropRules.BODIES = table.freeze({
	CleanACat_Prop_TravelStall = body(10.1, 8, 6.5, -0.15, -0.25),
	CleanACat_Prop_EventBooth = body(8.8, 8, 5.4, 0, 0.7),
	CleanACat_Prop_CodeStall = body(6.8, 8, 3.6, 0, -0.6),
	CleanACat_Prop_IdeasBoard = body(9.8, 8, 1.6, 0, -0.1),
	CleanACat_Prop_FeedbackMailbox = body(5.8, 7, 3.4, 0.1, 0.8),
	CleanACat_Prop_AdventBoard = body(11.2, 8, 4.1, 0, -1.05),
	CleanACat_Prop_GroupStand = body(8, 8, 7.1, 0, -0.35, false),
	-- (freePetStand) its round dais, 7.4 across, is the widest part a player meets
	CleanACat_Prop_FreePetStand = body(7.4, 8, 7.4, 0, 0, false),
	-- (freePetSign) its step, 10 wide and 7 deep, the biggest whose back corners stay within BACK_LIMIT and whose
	-- ring stays off the road at the Gift spot; the board is its front, so the ring starts 0.5 off the step
	CleanACat_Prop_FreePetSign = body(10, 8, 7, 0, 0, false),
	CleanACat_Prop_Leaderboards = body(32.4, 8, 2.2, 0, 0),
	CleanACat_Prop_LeaderboardsWide = body(41.8, 8, 2.2, 0, 0),
}) :: { [string]: Body }
-- (stationLayout) Studs of ring past the body's longer half side, so a player touching the station's front or side
-- stands inside its ring.
TownPropRules.RING_MARGIN = 3

-- (ringFront) A ring in front of its stand: its radius (Cat Cafe's 5.6 made a little bigger, so the picture reads from
-- across the square) and the studs of floor between the body's front and the ring's back rim.
TownPropRules.FRONT_FLAG = "ringFront"
TownPropRules.FRONT_RADIUS = 6
TownPropRules.FRONT_GAP = 1
TownPropRules.FRONT_ATTRIBUTE = "TownFront" -- on each placed prop: whether it was placed with ringFront on
-- (ringFront) Where stands stand instead, as SPREAD. The Pet Stall keeps its Spot_: its buy is range checked from it.
TownPropRules.FRONT_SPOTS = table.freeze({
	Feedback = table.freeze({ from = "Board", turn = -9, radius = 53.9 }),
	Board = table.freeze({ from = "Board", turn = 7.5, radius = 52 }),
	EventBooth = table.freeze({ from = "EventBooth", turn = 8.5, radius = 54 }),
	Advent = table.freeze({ from = "EventBooth", turn = -8.5, radius = 55.1 }),
}) :: { [string]: Spread }

-- (ringBack, issue 3598) Stands moved back toward the paving's edge, their rings with them. Same bearings as
-- FRONT_SPOTS (the Stall and the Codes stand keep theirs); each `radius` is the most whose back corners (the model's,
-- winter snow included) stay within BACK_LIMIT, and each ring the most, up to FRONT_RADIUS, whose inner rim stays
-- ROAD_EDGE from the fountain. The Pet Stall moves 2.9 studs out: its ring's far edge stays within 12 studs of
-- Spot_Stall, inside TownStallRules.REACH.
TownPropRules.BACK_FLAG = "ringBack"
TownPropRules.BACK_ATTRIBUTE = "TownBack" -- on each placed prop: whether it was placed with ringBack on
TownPropRules.ROAD_EDGE = 42 -- studs from the fountain: the tan road's outer edge (41.7) and a little
TownPropRules.BACK_LIMIT = 58.5 -- studs from the fountain a stand's back may reach
TownPropRules.BACK_GAP = 0.5 -- studs of floor between the body's front and the ring
TownPropRules.BACK_SPOTS = table.freeze({
	Stall = table.freeze({ from = "Stall", turn = 0, radius = 54.9 }),
	EventBooth = table.freeze({ from = "EventBooth", turn = 8.5, radius = 54.9 }),
	Codes = table.freeze({ from = "Codes", turn = 0, radius = 56.5 }),
	Feedback = table.freeze({ from = "Board", turn = -9, radius = 54.4 }),
	Advent = table.freeze({ from = "EventBooth", turn = -8.5, radius = 57.2 }),
	Gift = table.freeze({ from = "Gift", turn = 0, radius = 54.5 }),
}) :: { [string]: Spread }
TownPropRules.BACK_RINGS = table.freeze({
	Stall = 4.4,
	EventBooth = 5.15,
	Codes = 5.8,
	Feedback = 5.5,
	Advent = 5.8,
	Gift = 4.1,
}) :: { [string]: number }
-- (freePetStand, issue 3600) Stations that step back only while they stand as one of these assets: the free pet
-- stand (Gift) as the new stand, its canopy's back (3.95 studs round) at radius 58.45; the group stand it replaces,
-- deeper, keeps its spot and ring. (freePetSign, issue 4054) The sign steps back the same: its open lid's back
-- corners (3.24 behind the pivot, 3.5 to each side) reach radius 57.85, and its ring's inner rim is at 43.
TownPropRules.BACK_ONLY = table.freeze({
	Gift = table.freeze({ "CleanACat_Prop_FreePetStand", "CleanACat_Prop_FreePetSign" }),
}) :: { [string]: { string } }

-- (stationLayout) The short name over each station: what it is, in a word or two (Derek: "playable from pictures"
-- does not mean no text; short clear text with the pictures).
TownPropRules.TITLES = table.freeze({
	Leaderboards = "Top Players",
	Stall = "Market",
	EventBooth = "Winter Event",
	Codes = "Codes",
	Board = "Ideas Board",
	Feedback = "Feedback",
	Advent = "Advent Calendar",
	Gift = "Free Pet",
}) :: { [string]: string }

function TownPropRules.bodyOf(asset: string): Body?
	local found: Body? = TownPropRules.BODIES[asset]
	return found
end

-- The walk-up ring's radius round `asset`'s middle, nil when it has no body.
function TownPropRules.ringRadius(asset: string): number?
	local found = TownPropRules.bodyOf(asset)
	if found == nil then
		return nil
	end
	return math.max(found.size.X, found.size.Z) / 2 + TownPropRules.RING_MARGIN
end

-- (ringFront) Studs along `asset`'s front (-Z) from its pivot to the near rim of a ring in front of its body, nil when
-- it has no body. The ring's middle is that plus its radius, level with the body's middle side to side. `gap` is the
-- floor between the body and the ring (FRONT_GAP when nil; BACK_GAP with ringBack).
function TownPropRules.frontOffset(asset: string, gap: number?): number?
	local found = TownPropRules.bodyOf(asset)
	if found == nil then
		return nil
	end
	return math.max(found.size.Z / 2 - found.at.Z, 0) + (gap or TownPropRules.FRONT_GAP)
end

-- (ringBack) Whether `station` standing as `asset` steps back with ringBack on: it has a BACK_SPOTS spot, and when
-- BACK_ONLY names an asset for it, it stands as that one.
function TownPropRules.stepsBack(station: string, asset: string?): boolean
	if TownPropRules.BACK_SPOTS[station] == nil then
		return false
	end
	local only: { string }? = TownPropRules.BACK_ONLY[station]
	return only == nil or (asset ~= nil and table.find(only, asset) ~= nil)
end

-- The asset `station`'s prop stands as now (assetOf), nil when no prop stands there.
function TownPropRules.stationAsset(station: string, isOn: (string) -> boolean): string?
	for _, prop in TownPropRules.PROPS do
		if prop.station == station then
			return TownPropRules.assetOf(prop, isOn)
		end
	end
	return nil
end

-- (ringBack) The ring for `station` in front of its stand: its radius and the studs from the pivot to its near rim
-- (as frontOffset). With `back` (ringBack on) a station in BACK_RINGS gets that ring and BACK_GAP; else FRONT_RADIUS
-- and FRONT_GAP. Nil when `asset` has no body.
function TownPropRules.frontRing(station: string, asset: string, back: boolean?): (number?, number?)
	local ring: number? = if back and TownPropRules.stepsBack(station, asset)
		then TownPropRules.BACK_RINGS[station]
		else nil
	local offset = TownPropRules.frontOffset(asset, if ring then TownPropRules.BACK_GAP else nil)
	if offset == nil then
		return nil, nil
	end
	return ring or TownPropRules.FRONT_RADIUS, offset
end

-- The point `turn` degrees round `centre` from `from` and `radius` studs out, at `from`'s height (the map's bearing:
-- a point at bearing a is (sin a, cos a), and a turn adds to a). Plain Vector3 maths, so specs cover it.
function TownPropRules.spreadPoint(
	from: Vector3,
	centre: Vector3,
	turn: number,
	radius: number
): Vector3
	local bearing = math.atan2(from.X - centre.X, from.Z - centre.Z) + math.rad(turn)
	return Vector3.new(
		centre.X + math.sin(bearing) * radius,
		from.Y,
		centre.Z + math.cos(bearing) * radius
	)
end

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

-- The frame of `station`'s spot: the town's Spot_<station> from `find` (name to world frame), nil when it has none.
-- With `spread` (stationLayout on) a station in SPREAD stands at its own spot round the fountain instead, its -Z
-- facing the fountain like every Spot_; with `aside` too (standsAside on) a station in ASIDE stands there; with
-- `front` too (ringFront on) a station in FRONT_SPOTS stands there, whatever `aside` says; with `back` too (ringBack
-- on) a station in BACK_SPOTS stands there (callers pass `back` only where stepsBack says the stand steps back).
function TownPropRules.spotFrame(
	station: string,
	find: (string) -> CFrame?,
	spread: boolean?,
	aside: boolean?,
	front: boolean?,
	back: boolean?
): CFrame?
	local moved: Spread? = if spread then TownPropRules.SPREAD[station] else nil
	if moved and aside then
		local beside: Spread? = TownPropRules.ASIDE[station]
		moved = beside or moved
	end
	local ahead: Spread? = if spread and front then TownPropRules.FRONT_SPOTS[station] else nil
	moved = ahead or moved
	local behind: Spread? = if spread
			and front
			and back
		then TownPropRules.BACK_SPOTS[station]
		else nil
	moved = behind or moved
	if moved then
		local from = find(TownPropRules.SPOT_PREFIX .. moved.from)
		local a = find(TownPropRules.SPOT_PREFIX .. TownPropRules.ACROSS[1])
		local b = find(TownPropRules.SPOT_PREFIX .. TownPropRules.ACROSS[2])
		if from and a and b then
			local centre = (a.Position + b.Position) / 2
			local at = TownPropRules.spreadPoint(from.Position, centre, moved.turn, moved.radius)
			return CFrame.lookAt(at, Vector3.new(centre.X, at.Y, centre.Z))
		end
	end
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

-- The asset `prop` should stand as now: its swap's while the swap's switch is on (and that swap's own `over` while
-- its switch is on too), else its own.
function TownPropRules.assetOf(prop: Prop, isOn: (string) -> boolean): string
	local asset = prop.asset
	local swap = prop.swap
	while swap and isOn(swap.flag) do
		asset = swap.asset
		swap = swap.over
	end
	return asset
end

-- Every switch `prop`'s swaps read, in order, so a placed prop is looked at again when one turns.
function TownPropRules.swapFlags(prop: Prop): { string }
	local out: { string } = {}
	local swap = prop.swap
	while swap do
		table.insert(out, swap.flag)
		swap = swap.over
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
