--!strict
-- BuilderRounds: the builder works around what he is building (switch builderRounds, issue 1739). Derek, 2026-12-04:
-- "give the builder something like a hammer and changing animations to show / switch between positions ... have him
-- walk from side to side" and "for builder also show him working around what hes actually working on upgrading".
--
-- The server's builder (StationService's "Builder", Role Builder, with his Hammer) stands by the builder board and
-- hammers there while a build runs (his Building attribute). With this switch on, on the owner's own device only:
--
--   target   the build that runs is found from the Builds remote: a station's spot (SpaLayout.STATIONS), the VIP
--            Room's door, or a site model in the plot that carries EndsAt (the Garden, the back door, the hotel's
--            rooms); a station spot with nothing on it counts as a SPOT_SIZE box
--   rounds   the real builder is hidden (each part's own Transparency, saved and given back) and a copy of him walks
--            round the target (near side, a flank, near side, the other flank), facing it: at each he stands a moment, then hammers for a while
--            (CustomerMotion walks his legs as he moves and swings the hammer while the copy's Building is set)
--   end      the build stops, the builder is gone, the switch goes off, or the player has Reduced Motion:
--            the copy goes and the real builder shows again by the board
--   (builderAway, issue 2575) a server redraw mid-build gives a new real builder: the round goes on with the same copy
--            (it used to start again from the board, a jump). When his build ends the copy is not destroyed but handed
--            to BuilderPuff, which walks it home and puffs it out, and a new build takes a leaving copy back
--            (BuilderPuff.take), so he turns round instead of popping up at the board. The finish moment borrows the
--            copy with `take` and gives it back with `giveBack`; while it is lent no new copy is made.
--
-- Client only and cosmetic; nothing here reaches the server. Other players see the builder by the board as before.
--
--   BuilderRounds.spots(center, size, from) -> { Vector3 }   pure: where he works round a box of `size` at `center`,
--                                                            starting on the side nearest `from`
--   BuilderRounds.leg(t, walkSeconds) -> (walk, building)    pure: at t seconds into a leg, how far along the walk
--                                                            (0 to 1) and whether he hammers now
--   BuilderRounds.walkSeconds(distance) -> number            pure: a walk's length
--   BuilderRounds.clear(spots, blocked) -> { Vector3 }       pure: the round without the spots a wall cuts off
--
-- Walls (Sync's dev run of 1808, Garden build: one flank was behind the spa's back wall, so he walked through it
-- every round). Each spot whose straight walk from the near side hits something (a ray at waist height that ignores
-- the build, the builders and every character) is dropped, and the round goes on with the spots left: the near side
-- and the flank that is clear, or the near side alone.
--   BuilderRounds.start(isOn)                                binds once
--   BuilderRounds.take() -> Model?                           (builderAway) lends the working copy to the finish
--                                                            moment; nil when there is none or the switch is off
--   BuilderRounds.giveBack(copy)                             the moment is over: BuilderPuff walks the copy home
--
-- Build site (switch buildSite, issue 1865; Derek 2026-12-06: "have some sort of constructions animation/area while
-- hes working on it and give him tools / different positions / animations he switches between"). With it on too, a
-- round also puts out a small site at the build (two cones either side of where he works, a stack of planks, and,
-- where nothing is built yet, a frame of posts and beams over the spot, so his tools meet wood and not the air), and he
-- changes tool at each spot round the build: the hammer, a saw (short push and pull strokes, low), then a paint brush
-- (long up and down strokes). The copy's BuildTool attribute names the tool and CustomerMotion picks the pose
-- (StaffPose.saw, StaffPose.paint). The props and tools are Model-Agent's CleanACat_Prop_Cone, _Planks, _Saw and
-- _PaintBrush when they are in Assets, else plain PH_ parts. All of it goes with the copy.
--   BuilderRounds.task(index) -> string                      pure: the tool at the `index`th spot of a round
--   BuilderRounds.flank(work, center) -> (cones, pile, toward)  pure: the cones either side of where he first works
--                                                            (`work`, the round's first spot, always on his side of
--                                                            any wall), the plank pile past one, the way to the build
--   (issue 1910, Sync on the Garden build: cones at the box's near corners stood behind the spa's back wall while he
--   worked inside it; now the site is where he works)
--
-- Kit (switch builderKit, issue 3349). Derek, 2026-12-16: "sometimes builder in corner still just sits hitting
-- nothing" and "and a random toolbox on ground when he disapears for a bit". With it on too:
--   place    a build with no site of its own (seats, the hand jug, the Counter, rinsers, signs, tub looks) is worked
--            at where it will stand (BuildScene.spotOf, the ghost's own placement; a tub look at the tub)
--   idle     a build with no place he can reach: the real builder is marked BuilderIdle on this device and
--            CustomerMotion does not swing his hammer, so he stands still by the board
--   toolbox  the server's toolbox by the board is hidden on this device whenever the real builder is (his copy works
--            at the build, or BuilderPuff hides him while he waits to go), and a copy of it stands beside where he
--            works
--   BuilderRounds.kitAt(work, center) -> (Vector3, Vector3)  pure: where the toolbox copy stands beside his first
--                                                            spot, and the way it faces
--   BuilderRounds.kitHidden(real, rounding, puffOn) -> boolean   pure: whether the board's toolbox is hidden
--
-- Ground and fit (issue 3725). Derek, 2026-12-21: "builder floating for some builds", "make sure hes always standing
-- on ground if he can't reach he can just hit the air" and "the water jug build is way too big of constructions
-- area". A Hand Jug hangs over its tub, so the box's floor (where he stood) was in the air; and a build with a copy at
-- several places (a Rinser on every tub, the seats) was worked round one box over all of them.
--   (switch builderGround) every spot he stands on is put on the ground under it: a ray down that starts no higher
--            than just over the spa's floor, so it never lands him on a tub or a counter; a spot with nothing under
--            it keeps its height. A build that stands over something (its box's floor well above the ground) gets
--            no frame of posts. He hammers where he stands, at the air if the build is out of reach.
--   (switch siteFit) a build with copies at several places is worked at the copy nearest the player
--            (BuildScene.spotOf with `near`), so the site is that one jug's size.
--   BuilderRounds.rayTop(spotY, floorY) -> number            pure: the height the ground ray starts from
--   BuilderRounds.groundAt(at, ignore) -> number?            the ground's height under `at`, nil when none is near
--   BuilderRounds.clearOf(spots, ignore) -> { Vector3 }      the walls check, for BuildScene's own round
--   (switch builderMove) Derek, 2026-12-21: "i finished the tubs and not the hotel but hes still working on tubs".
--            With two builds running (the extra builder), the round worked at the station build first; when that one
--            finished the builder still had a build (the hotel room), so the round never ended and he went on at the
--            finished tubs with the site still up. Now a round remembers its build, and when the build he should work
--            on changes, the round ends (he walks off, BuilderPuff) and a new one starts at the new build.
--   BuilderRounds.itemOf(builds) -> string?                  pure: the build the builder works on now
-- Wash clear (switch washNoSite, issue 3729). Derek, 2026-12-21: "make sure construction areas never ruin minigame
-- scene" (the site's frame stood round the tub and the builder copy in front of the camera while a cat was washed).
-- With it on, while the close-up wash view is up (Spa/WashView.active) everything in this effect's folder (the
-- working copy, his site, his toolbox copy, a copy walking home) is hidden on this device with
-- LocalTransparencyModifier, and shown again when the view goes down. The round itself goes on unseen.
--
-- One builder (switch builderOne, issue 4016). Derek, 2026-12-22, with a picture of two builders at one build: "only 1
-- build going but i have 2 builders 1 is just bugged in corner". The server draws one builder (the Second Builder
-- pass is no figure in the world); the second one was the real builder showing at his own spot while his copy worked.
-- A round hid the real builder's parts once, when it began or took over a new one (`adopt`). A redraw of the spa
-- mid-build (a second build starts or ends, a build waits for its tap, a hotel or expedition change) sends a new
-- builder whose Model can be here before his parts: `adopt` found no parts to hide and never looked again. A finish
-- scene that held the copy showed him too, and a build that was out of range when it started never got its builder.
-- With the switch on:
--   veil     the plot's own builder is hidden on this device (each part's own Transparency, kept and given back)
--            while any copy of him is out: the working copy, one a finish scene holds, one walking home. It is looked
--            at every KIT_EVERY seconds and whenever a builder appears, and a part of his that arrives later is hidden
--            as it comes. The board's toolbox is hidden by the same rule.
--   lent     a copy on its way home is lent to a finish scene like the working one (`take`), so no second copy starts
--            a round meanwhile; a scene that never gives it back loses it after LENT_MAX seconds, and it walks home.
--            A builder a scene made for itself, none being out, counts as lent too (`cover`)
--   stray    a builder copy in this effect's folder that nobody owns (not the round's, not lent, not walking home) is
--            removed
--   far      a build out of RANGE when its round should start is tried again once the player is back in range, and a
--            builder whose parts are not here yet is tried again at the next look
--   BuilderRounds.realHidden(rounding, lent, walking) -> boolean   pure: whether the plot's own builder is hidden
--   BuilderRounds.lentOver(hasCopy, seconds) -> boolean            pure: a lent copy is gone or was kept too long
--   BuilderRounds.far(distance) -> boolean                         pure: too far from the camera for a round
--   BuilderRounds.bare(real, work)                                 runs `work` with `real` as the server drew him
--                                                                  (BuildMoment clones him for a scene)
--
-- Two builders (switch builderTwo, issue 4050; needs builderOne, builderAway and builderMove). The Second Builder
-- pass runs two builds at once, yet one builder was seen: he worked at one build and nobody stood at the other.
-- The server still draws one builder. With the switch on, on the device of an owner who has the pass (the player's
-- pass attribute):
--   rounds   one round per running build, at most two, each with its own copy of the builder, its own site and
--            toolbox copy. A round belongs to its build: when that build ends its copy walks home, and the other
--            goes on untouched. A second copy starts a step (AHEAD studs) along its own way from the board.
--   sites    a site model that counts down (the Garden, the back door, the VIP door) is a build's own only by its
--            name, or by an EndsAt no other running build has, so two builds never share one site
--   scenes   a finish scene asks for the builder of its build (`take(at, item)`): the round of that build, else a
--            copy walking home (the nearest), else, with a builder still free, none (the scene makes its own, which
--            counts as lent), else the working one nearest the scene, who goes back to his build after it
--   count    figures out (working, lent, walking home) never pass the builders the player has: one, or two with
--            the pass. Without the pass, or with the switch off, everything is as before: one round.
--   BuilderRounds.itemsOf(builds, most) -> { string }             pure: the builds that get a builder, in slot order
--   BuilderRounds.builders(twoOn, hasPass) -> number              pure: how many builder figures may be out
--   BuilderRounds.ownSite(name, sameEnds, names, others) -> boolean   pure: whether a counting model is a build's site
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local BuilderPuff = require(script.Parent:WaitForChild("BuilderPuff"))

local BuilderRounds = {}

BuilderRounds.FLAG = "builderRounds"
BuilderRounds.NAME = "Builder"
BuilderRounds.SPOTS = 4 -- the near side, one flank, the near side again, the other flank (never across the build)
BuilderRounds.GAP = 1.6 -- studs out from the target's box
BuilderRounds.SPOT_SIZE = Vector3.new(5, 4, 5) -- a station spot with nothing built on it yet
BuilderRounds.SPEED = 5 -- studs a second, an unhurried walk
BuilderRounds.MIN_WALK = 0.6
BuilderRounds.STAND = 0.5 -- seconds he stands before he starts hammering
BuilderRounds.HAMMER = 3.2 -- seconds of hammering at each spot
BuilderRounds.RANGE = 160 -- studs from the camera; further away nothing is done
BuilderRounds.WAIST = 1.5 -- studs over the floor the wall check's ray runs at
BuilderRounds.SITE_FLAG = "buildSite"
BuilderRounds.TOOL_ATTRIBUTE = "BuildTool" -- on the copy: "hammer", "saw" or "paint"
BuilderRounds.TASKS = table.freeze({ "hammer", "saw", "paint" }) :: { string }
BuilderRounds.CONE_SIDE = 1.8 -- (issue 1910) studs to each side of where he first works
BuilderRounds.CONE_AHEAD = 0.5 -- studs on toward the build
BuilderRounds.PILE_SIDE = 3.2 -- the planks, past the left cone
BuilderRounds.FRAME = 0.3 -- the cover frame's post and beam thickness
BuilderRounds.KIT_FLAG = "builderKit"
BuilderRounds.IDLE_ATTRIBUTE = "BuilderIdle" -- on the real builder, this device only: CustomerMotion does not swing
BuilderRounds.TOOLBOX = "Toolbox" -- StationService's toolbox by the board
BuilderRounds.KIT_BACK = 1.3 -- studs from his first spot away from the build
BuilderRounds.KIT_SIDE = 1.1 -- studs to his right
BuilderRounds.KIT_EVERY = 0.2 -- seconds between toolbox looks (BuilderPuff looks as often)
BuilderRounds.GROUND_FLAG = "builderGround"
BuilderRounds.MOVE_FLAG = "builderMove"
BuilderRounds.FIT_FLAG = "siteFit"
BuilderRounds.GROUND_UP = 1.5 -- studs over the spa's floor (or the spot, if lower) the ground ray starts
BuilderRounds.GROUND_DOWN = 14 -- studs the ground ray looks down
BuilderRounds.FRAME_OVER = 1 -- studs a box's floor may sit over the ground and still get a frame of posts
BuilderRounds.CLEAR_FLAG = "washNoSite"
BuilderRounds.ONE_FLAG = "builderOne"
BuilderRounds.LENT_MAX = 20 -- (builderOne) seconds a finish scene may hold the copy (the longest scene is under 6)
BuilderRounds.TWO_FLAG = "builderTwo"
BuilderRounds.PASS = "SecondBuilder" -- the pass that gives the second builder (the player's Pass_ attribute)
BuilderRounds.AHEAD = 2.5 -- (builderTwo) studs along his own way from the board a second copy starts
BuilderRounds.SLOTS = table.freeze({ "station", "room", "extra" }) :: { string } -- the Builds remote's keys
local FOLDER = BuilderPuff.FOLDER -- "CleanACat_Fx_BuilderRounds"
BuilderRounds.FOLDER_NAME = FOLDER
local WOOD = Color3.fromRGB(196, 150, 98)
local siteOn: () -> boolean = function()
	return false
end
local kitOn: () -> boolean = function()
	return false
end
local groundOn: () -> boolean = function()
	return false
end
local fitOn: () -> boolean = function()
	return false
end
local oneOn: () -> boolean = function()
	return false
end
-- (builderTwo) how many builder figures may be out at once: 1, or 2 with the switch and the pass
local most: () -> number = function()
	return 1
end

function BuilderRounds.spots(center: Vector3, size: Vector3, from: Vector3): { Vector3 }
	local flat = Vector3.new(from.X - center.X, 0, from.Z - center.Z)
	local toward = if flat.Magnitude > 0.1 then flat.Unit else Vector3.new(0, 0, 1)
	local side = Vector3.new(-toward.Z, 0, toward.X)
	local reachFront = math.max(size.X, size.Z) / 2 + BuilderRounds.GAP
	local floor = center.Y - size.Y / 2
	local base = Vector3.new(center.X, floor, center.Z)
	-- the near side first, then one flank, back to the near side and the other flank: every leg goes round the
	-- near corners, never across the build (Review-QA on 1808: flank to flank cut through it)
	local front = base + toward * reachFront
	return {
		front,
		base + side * reachFront + toward * (reachFront * 0.5),
		front,
		base - side * reachFront + toward * (reachFront * 0.5),
	}
end

function BuilderRounds.clear(spots: { Vector3 }, blocked: { boolean }): { Vector3 }
	local kept: { Vector3 } = {}
	for i, spot in spots do
		if not blocked[i] and (#kept == 0 or kept[#kept] ~= spot) then
			table.insert(kept, spot)
		end
	end
	-- a round goes back to its start, so a last spot the same as the first is the same visit
	if #kept > 1 and kept[#kept] == kept[1] then
		table.remove(kept)
	end
	return kept
end

function BuilderRounds.walkSeconds(distance: number): number
	return math.max(distance / BuilderRounds.SPEED, BuilderRounds.MIN_WALK)
end

function BuilderRounds.leg(t: number, walkSeconds: number): (number, boolean)
	if t < walkSeconds then
		local u = math.clamp(t / walkSeconds, 0, 1)
		return u * u * (3 - 2 * u), false
	end
	return 1, t >= walkSeconds + BuilderRounds.STAND
end

function BuilderRounds.task(index: number): string
	local n = #BuilderRounds.TASKS
	return BuilderRounds.TASKS[((math.max(math.floor(index), 1) - 1) % n) + 1]
end

function BuilderRounds.flank(work: Vector3, center: Vector3): ({ Vector3 }, Vector3, Vector3)
	local d = Vector3.new(center.X - work.X, 0, center.Z - work.Z)
	local toward = if d.Magnitude > 0.05 then d.Unit else Vector3.new(0, 0, -1)
	local side = Vector3.new(-toward.Z, 0, toward.X)
	local s, f = BuilderRounds.CONE_SIDE, BuilderRounds.CONE_AHEAD
	local cones = { work + side * s + toward * f, work - side * s + toward * f }
	return cones, work - side * BuilderRounds.PILE_SIDE - toward * 0.3, toward
end

function BuilderRounds.kitAt(work: Vector3, center: Vector3): (Vector3, Vector3)
	local d = Vector3.new(center.X - work.X, 0, center.Z - work.Z)
	local toward = if d.Magnitude > 0.05 then d.Unit else Vector3.new(0, 0, -1)
	local side = Vector3.new(-toward.Z, 0, toward.X)
	return work - toward * BuilderRounds.KIT_BACK + side * BuilderRounds.KIT_SIDE, side
end

function BuilderRounds.itemOf(builds: { [string]: any }): string?
	local build = builds.station or builds.room or builds.extra -- extra: the Second Builder's (anyTwoBuilds)
	local item = if type(build) == "table" then build.item else nil
	return if type(item) == "string" then item else nil
end

-- (builderTwo) The builds that get a builder: the running ones in slot order, at most `count`.
function BuilderRounds.itemsOf(builds: { [string]: any }, count: number): { string }
	local items: { string } = {}
	for _, slot in BuilderRounds.SLOTS do
		local build = builds[slot]
		local item = if type(build) == "table" then build.item else nil
		if type(item) == "string" and #items < count and table.find(items, item) == nil then
			table.insert(items, item)
		end
	end
	return items
end

-- (builderTwo) How many builder figures may be out at once.
function BuilderRounds.builders(twoOn: boolean, hasPass: boolean): number
	return if twoOn and hasPass then 2 else 1
end

-- (builderTwo) Whether a model that counts down is a build's site: it carries one of the build's site names
-- (`names`); else it must not carry another running build's (`others`) and must end when this build alone ends.
function BuilderRounds.ownSite(
	name: string,
	sameEnds: boolean,
	names: { string },
	others: { string }
): boolean
	if table.find(names, name) ~= nil then
		return true
	end
	return sameEnds and table.find(others, name) == nil
end

function BuilderRounds.rayTop(spotY: number, floorY: number?): number
	return math.min(spotY, floorY or spotY) + BuilderRounds.GROUND_UP
end

function BuilderRounds.kitHidden(real: boolean, rounding: boolean, puffHides: boolean): boolean
	-- the toolbox shows only while the real builder himself stands by the board
	return not real or rounding or puffHides
end

function BuilderRounds.realHidden(rounding: boolean, lentOut: boolean, walking: boolean): boolean
	-- one builder is seen: the plot's own shows only while no copy of him is out
	return rounding or lentOut or walking
end

function BuilderRounds.lentOver(hasCopy: boolean, seconds: number): boolean
	return not hasCopy or seconds >= BuilderRounds.LENT_MAX
end

function BuilderRounds.far(distance: number): boolean
	return distance > BuilderRounds.RANGE
end

local function legSeconds(walkSeconds: number): number
	return walkSeconds + BuilderRounds.STAND + BuilderRounds.HAMMER
end

type Round = {
	real: Model,
	copy: Model,
	saved: { [BasePart]: number },
	spots: { Vector3 },
	center: Vector3,
	index: number,
	from: Vector3,
	legAt: number,
	walk: number,
	lift: number, -- the copy's pivot height over its feet
	-- (buildSite) the site's props, and each tool's parts with their own Transparency
	site: Folder?,
	tools: { [string]: { [BasePart]: number } }?,
	kit: Model?, -- (builderKit) the toolbox copy beside where he works
	item: string?, -- (builderMove) the build this round works on
}

-- The rounds going on: one, or (builderTwo) one per running build, at most two.
local rounds: { Round } = {}
-- a builder with no target found for a build (by its item, "" for none): not looked at again until the builds change
local gaveUp: { [string]: Model } = {}
local running: { [string]: any } = {} -- the Builds remote's builds, by slot
local lent = false -- (builderAway) the finish moment holds the copy
-- (builderOne) the lent copy and when it went; the build a round was not started for because it was out of range
local lentCopy: Model? = nil
local lentAt = 0
local farFrom: { [string]: Vector3 } = {} -- by the build's item
-- (builderOne) the plot's own builder hidden on this device: his parts with their own Transparency
local veiled: { [BasePart]: number } = {}
local veiledReal: Model? = nil
local veilWatch: RBXScriptConnection? = nil

local function partsOf(model: Model): { BasePart }
	local list: { BasePart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(list, d :: BasePart)
		end
	end
	return list
end

local function veilPart(part: BasePart)
	if veiled[part] == nil then
		veiled[part] = part.Transparency
	end
	if part.Transparency ~= 1 then
		part.Transparency = 1
	end
end

-- (builderOne) The hidden builder shows again as the server drew him.
local function unveil()
	local watch = veilWatch
	veilWatch = nil
	if watch then
		watch:Disconnect()
	end
	for part, own in veiled do
		if part.Parent then
			part.Transparency = own
		end
	end
	table.clear(veiled)
	veiledReal = nil
end

-- (builderOne) Hides `real`, every part he has now and every part that arrives later.
local function veil(real: Model)
	if veiledReal ~= real then
		unveil()
		veiledReal = real
	end
	if veilWatch == nil then
		veilWatch = real.DescendantAdded:Connect(function(d: Instance)
			if d:IsA("BasePart") then
				veilPart(d :: BasePart)
			end
		end)
	end
	for _, part in partsOf(real) do
		veilPart(part)
	end
end

function BuilderRounds.bare(real: Model, work: () -> ())
	if veiledReal ~= real then
		work()
		return
	end
	for part, own in veiled do
		if part.Parent then
			part.Transparency = own
		end
	end
	local ok, problem: any = pcall(function(): any
		work()
		return nil
	end)
	for part in veiled do
		if part.Parent then
			part.Transparency = 1
		end
	end
	if not ok then
		error(problem, 0)
	end
end

-- Ends the round. Its copy is destroyed, or with `keep` returned with only its own hammer, for BuilderPuff or the
-- finish moment.
local function stop(r: Round?, keep: boolean?): Model?
	if r == nil then
		return nil
	end
	local index = table.find(rounds, r)
	if index then
		table.remove(rounds, index)
	end
	if r.site then
		r.site:Destroy()
	end
	if r.kit then
		r.kit:Destroy()
	end
	for part, was in r.saved do
		if part.Parent then
			part.Transparency = was
		end
	end
	if not keep then
		r.copy:Destroy()
		return nil
	end
	-- the saw and the brush were made for this round; the hammer is his own
	local tools = r.tools
	if tools then
		for name, parts in tools do
			for part, own in parts do
				if name == "hammer" then
					part.Transparency = own
				else
					part:Destroy()
				end
			end
		end
	end
	r.copy:SetAttribute(BuilderRounds.TOOL_ATTRIBUTE, nil)
	r.copy:SetAttribute("Building", false)
	return r.copy
end

-- The round is over because his build ended: with builderAway the copy walks home (BuilderPuff), else it goes.
local function finish(r: Round?)
	local copy = stop(r, BuilderPuff.on())
	if copy then
		BuilderPuff.hand(copy)
	end
end

local function lend(copy: Model?): Model?
	lent = copy ~= nil
	lentCopy = copy
	lentAt = os.clock()
	return copy
end

-- The builder for a finish scene that stands at `at` for the build `item` (both optional: the one builder).
function BuilderRounds.take(at: Vector3?, item: string?): Model?
	if not BuilderPuff.on() then
		return nil
	end
	local r: Round? = nil
	if most() < 2 then
		r = rounds[1]
	elseif item ~= nil then
		-- (builderTwo) the builder of the build that finished (`item` may be a catalogue piece's name, "<id>_<spot>")
		for _, each in rounds do
			local id = each.item
			if id ~= nil and (id == item or string.sub(item, 1, #id + 1) == id .. "_") then
				r = each
			end
		end
	end
	if r == nil then
		-- (builderOne) a copy on its way home is lent like the working one, so no second copy starts a round meanwhile
		local walking = if oneOn() then BuilderPuff.take(at) else nil
		if walking ~= nil then
			return lend(walking)
		end
		if #rounds == 0 or #rounds + (if lent then 1 else 0) < most() then
			return nil -- (builderTwo) a builder is still free: the scene makes its own, which `cover` counts
		end
		-- (builderTwo) nobody is free: the working builder nearest the scene comes over, and goes back after it
		local nearest = math.huge
		for _, each in rounds do
			local gap = if at then (each.copy:GetPivot().Position - at).Magnitude else 0
			if gap < nearest then
				r, nearest = each, gap
			end
		end
	end
	return lend(stop(r, true))
end

function BuilderRounds.giveBack(copy: Model)
	lent = false
	lentCopy = nil
	BuilderPuff.hand(copy)
end

-- (builderOne) A finish scene made a builder of its own, none being out to borrow: he counts as the lent one, so
-- the plot's own is hidden and no round starts while he plays. The scene hands him on with `giveBack`.
function BuilderRounds.cover(copy: Model)
	if not oneOn() or not BuilderPuff.on() or lent or #rounds >= most() then
		return
	end
	lend(copy)
end

-- (builderAway) A redraw gave a new real builder while he still works: the copy goes on, the new one is hidden.
local function adopt(r: Round, real: Model)
	if oneOn() and next(r.saved) == nil then
		r.real = real -- (builderOne) the veil hides the new one, also the parts of his still on their way
		return
	end
	for part, was in r.saved do
		if part.Parent then
			part.Transparency = was
		end
	end
	table.clear(r.saved)
	for _, d in real:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d :: BasePart
			r.saved[p] = p.Transparency
			p.Transparency = 1
		end
	end
	r.real = real
end

-- The plot's stations folder and the build that the builder works on now (the station slot, else the room slot).
local function ownTarget(folder: Instance, item: string?): (Vector3?, Vector3?, Model?)
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local SpaLayout = require(Shared:WaitForChild("SpaLayout")) :: any
	if item == nil then
		return nil, nil, nil
	end
	local plot = folder.Parent
	-- (builderTwo) with two builds a site is a build's own by its name, or by an EndsAt no other build has; never
	-- just the first one found. The hotel's site is the back door, named for the door and not for the build.
	local ends: number? = nil
	local names: { string } = { item }
	local others: { string } = {}
	local each = most() > 1
	if each then
		local HotelRules = require(Shared:WaitForChild("HotelRules")) :: any
		local ExpansionRules = require(Shared:WaitForChild("ExpansionRules")) :: any
		local function named(id: string, list: { string })
			table.insert(list, id)
			if id == HotelRules.ID then
				table.insert(list, ExpansionRules.MODEL_NAME)
			end
		end
		table.clear(names)
		named(item, names)
		local otherEnds: { [number]: boolean } = {}
		for _, slot in BuilderRounds.SLOTS do
			local build = running[slot]
			if type(build) == "table" and type(build.item) == "string" then
				if build.item == item then
					ends = if type(build.endsAt) == "number" then build.endsAt else nil
				else
					named(build.item, others)
					if type(build.endsAt) == "number" then
						otherEnds[build.endsAt] = true
					end
				end
			end
		end
		if ends ~= nil and otherEnds[ends] then
			ends = nil -- two builds end at the same second: the time tells nothing
		end
	end
	-- a site model that counts down (the Garden, the back door, the hotel's rooms, the VIP Room's door)
	if plot then
		for _, d in plot:GetDescendants() do
			if
				d:IsA("Model")
				and d.Name ~= "Toolbox"
				and d:GetAttribute("EndsAt") ~= nil
				and (d.Name == item or d.Parent == folder or d.Parent == plot)
				and (
					not each
					or BuilderRounds.ownSite(
						d.Name,
						ends ~= nil and d:GetAttribute("EndsAt") == ends,
						names,
						others
					)
				)
			then
				local box, size = (d :: Model):GetBoundingBox()
				return box.Position, size, d :: Model
			end
		end
	end
	local slot = SpaLayout.slotOf(Players.LocalPlayer)
	if slot == nil then
		return nil, nil, nil
	end
	for _, entry in SpaLayout.STATIONS do
		if entry.id == item then
			local spot = SpaLayout.slotSpot(entry.spot, slot)
			local size = BuilderRounds.SPOT_SIZE
			return spot.Position + Vector3.new(0, size.Y / 2, 0), size, nil
		end
	end
	if item == SpaLayout.VIP_ID then
		local spot = SpaLayout.slotSpot(SpaLayout.VIP_SPOT, slot)
		local size = BuilderRounds.SPOT_SIZE
		return spot.Position + Vector3.new(0, size.Y / 2, 0), size, nil
	end
	return nil, nil, nil
end

-- (builderKit) A build with no site of its own is worked at where it will stand (the ghost's placement), and a tub
-- look at the tub. BuildScene is required here, not at the top: it requires BuildMoment, which requires this module.
local function target(folder: Instance, item: string?): (Vector3?, Vector3?, Model?)
	local center, size, site = ownTarget(folder, item)
	if center ~= nil or not kitOn() then
		return center, size, site
	end
	if item == nil then
		return nil, nil, nil
	end
	local effects = script.Parent :: Instance
	local module = effects:FindFirstChild("BuildScene")
	if module and module:IsA("ModuleScript") then
		local near: Vector3? = nil
		if fitOn() then
			local character = Players.LocalPlayer.Character
			local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
			local camera = Workspace.CurrentCamera
			near = if root and root:IsA("BasePart")
				then (root :: BasePart).Position
				elseif camera then camera.CFrame.Position
				else nil
		end
		local ok, at, box = pcall(function(): (Vector3?, Vector3?)
			return (require(module :: ModuleScript) :: any).spotOf(item, near)
		end)
		if ok and at ~= nil and box ~= nil then
			-- a flat piece (a sign, a rug) still gets a box he can stand round
			return at, Vector3.new(math.max(box.X, 2), math.max(box.Y, 1), math.max(box.Z, 2)), nil
		end
	end
	if string.sub(item, 1, 7) == "TubLook" then
		local Shared = ReplicatedStorage:WaitForChild("Shared")
		local SpaLayout = require(Shared:WaitForChild("SpaLayout")) :: any
		local slot = SpaLayout.slotOf(Players.LocalPlayer)
		if slot ~= nil then
			local spot = SpaLayout.slotTubSpot(slot)
			local size = BuilderRounds.SPOT_SIZE
			return spot.Position + Vector3.new(0, size.Y / 2, 0), size, nil
		end
	end
	return nil, nil, nil
end

local function copyOf(real: Model): Model?
	local was = real.Archivable
	real.Archivable = true
	local ok, made: any = false, nil
	-- (builderOne) a builder hidden on this device is copied as the server drew him
	BuilderRounds.bare(real, function()
		ok, made = pcall(function(): Instance
			return real:Clone()
		end)
	end)
	real.Archivable = was
	if not ok or not (made and made:IsA("Model")) then
		return nil
	end
	local copy = made :: Model
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			local p = d :: BasePart
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
		elseif
			d:IsA("ProximityPrompt")
			or d:IsA("Script")
			or d:IsA("LocalScript")
			or d:IsA("BillboardGui")
		then
			d:Destroy()
		end
	end
	copy:SetAttribute("Building", false)
	for _, d in copy:GetDescendants() do
		if d:IsA("BasePart") then
			(d :: BasePart).LocalTransparencyModifier = 0 -- (builderAway) the real one may be hidden on this device
		end
	end
	return copy
end

local function folderOut(): Folder
	local found = Workspace:FindFirstChild(FOLDER)
	if found and found:IsA("Folder") then
		return found :: Folder
	end
	local made = Instance.new("Folder")
	made.Name = FOLDER
	made.Parent = Workspace
	return made
end

-- (washNoSite) Is the close-up wash view up? Spa/WashView is found when asked (Effects loads before Spa).
local function inWash(): boolean
	local client = script.Parent.Parent
	local spa = if client then client:FindFirstChild("Spa") else nil
	local module = if spa then spa:FindFirstChild("WashView") else nil
	if not (module and module:IsA("ModuleScript")) then
		return false
	end
	local ok, WashView = pcall(require, module)
	if not ok or type(WashView) ~= "table" or type(WashView.active) ~= "function" then
		return false
	end
	local okActive, active = pcall(WashView.active)
	return okActive and active == true
end

-- (walls) The spots whose straight walk from the near side (the first spot) is clear at waist height.
local function walled(spots: { Vector3 }, ignore: { Instance? }): { Vector3 }
	local skip: { Instance } = {}
	for _, item in ignore do
		if item then
			table.insert(skip, item)
		end
	end
	local fx = Workspace:FindFirstChild(FOLDER)
	if fx then
		table.insert(skip, fx)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(skip, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = skip
	params.IgnoreWater = true
	local up = Vector3.new(0, BuilderRounds.WAIST, 0)
	local start = spots[1] + up
	local blocked: { boolean } = {}
	for i, spot in spots do
		local way = spot + up - start
		blocked[i] = way.Magnitude > 0.05 and Workspace:Raycast(start, way, params) ~= nil
	end
	return BuilderRounds.clear(spots, blocked)
end

function BuilderRounds.clearOf(spots: { Vector3 }, ignore: { Instance? }): { Vector3 }
	return walled(spots, ignore)
end

-- (builderGround) The spa floor's height in the player's plot (the doorway's floor), or nil.
local function floorY(): number?
	local ok, y = pcall(function(): number?
		local SpaLayout =
			require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("SpaLayout")) :: any
		local slot = SpaLayout.slotOf(Players.LocalPlayer)
		if slot == nil then
			return nil
		end
		return (SpaLayout.slotSpot("SpotDoorWay", slot) :: CFrame).Position.Y
	end)
	return if ok then y else nil
end

function BuilderRounds.groundAt(at: Vector3, ignore: { Instance? }): number?
	local skip: { Instance } = {}
	for _, item in ignore do
		if item then
			table.insert(skip, item)
		end
	end
	local fx = Workspace:FindFirstChild(FOLDER)
	if fx then
		table.insert(skip, fx)
	end
	for _, player in Players:GetPlayers() do
		if player.Character then
			table.insert(skip, player.Character)
		end
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.IgnoreWater = true
	local top = BuilderRounds.rayTop(at.Y, floorY())
	local from = Vector3.new(at.X, top, at.Z)
	local down = Vector3.new(0, -BuilderRounds.GROUND_DOWN, 0)
	for _ = 1, 8 do
		params.FilterDescendantsInstances = skip
		local hit = Workspace:Raycast(from, down, params)
		if hit == nil then
			return nil
		end
		local part = hit.Instance
		-- see-through or walk-through parts (a ghost, a ring, a glow) are not ground
		if
			part:IsA("BasePart")
			and ((part :: BasePart).Transparency >= 0.9 or not (part :: BasePart).CanCollide)
		then
			table.insert(skip, part)
		else
			return hit.Position.Y
		end
	end
	return nil
end

-- (builderGround) `spots` each put on the ground under it; one with no ground near keeps its height.
local function grounded(spots: { Vector3 }, ignore: { Instance? }): { Vector3 }
	local out: { Vector3 } = {}
	for i, spot in spots do
		local y = BuilderRounds.groundAt(spot, ignore)
		out[i] = if y then Vector3.new(spot.X, y, spot.Z) else spot
	end
	return out
end

-- (buildSite) An anchored, non-colliding prop part.
local function prop(name: string, size: Vector3, color: Color3, at: CFrame, parent: Instance): Part
	local part = Instance.new("Part")
	part.Name = name
	part.Size = size
	part.Color = color
	part.Material = Enum.Material.SmoothPlastic
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.CFrame = at
	part.Parent = parent
	return part
end

-- (buildSite) Model-Agent's asset `name` put with its bottom at `at`, or nil when it is not in Assets.
local function assetAt(name: string, at: CFrame, parent: Instance): Model?
	local assets = ReplicatedStorage:FindFirstChild("Assets")
	local found = if assets then assets:FindFirstChild(name) else nil
	if not (found and found:IsA("Model")) then
		return nil
	end
	local model: Model = (found :: Model):Clone() :: Model
	for _, part in partsOf(model) do
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
	end
	local box, size = model:GetBoundingBox()
	local pivot = model:GetPivot()
	local below = pivot.Position.Y - (box.Position.Y - size.Y / 2)
	model:PivotTo(at * CFrame.new(0, below, 0))
	model.Parent = parent
	return model
end

-- (buildSite) The site round the build: cones, planks and, over an empty spot, a frame of posts and beams.
local function makeSite(center: Vector3, size: Vector3, work: Vector3, empty: boolean): Folder
	local site = Instance.new("Folder")
	site.Name = "Site"
	local cones, pileAt, toward = BuilderRounds.flank(work, center)
	local facing = CFrame.lookAt(Vector3.zero, -toward)
	for _, at in cones do
		local spot = CFrame.new(at) * facing
		if assetAt("CleanACat_Prop_Cone", spot, site) == nil then
			prop(
				"PH_Cone",
				Vector3.new(0.7, 0.2, 0.7),
				Color3.fromRGB(255, 140, 60),
				spot * CFrame.new(0, 0.1, 0),
				site
			)
			local body = prop(
				"PH_Cone",
				Vector3.new(1.1, 0.45, 0.45),
				Color3.fromRGB(255, 140, 60),
				spot * CFrame.new(0, 0.75, 0) * CFrame.Angles(0, 0, math.pi / 2),
				site
			)
			body.Shape = Enum.PartType.Cylinder
			local band = prop(
				"PH_Cone",
				Vector3.new(0.25, 0.48, 0.48),
				Color3.fromRGB(250, 250, 245),
				spot * CFrame.new(0, 0.8, 0) * CFrame.Angles(0, 0, math.pi / 2),
				site
			)
			band.Shape = Enum.PartType.Cylinder
		end
	end
	-- the planks lie past one cone, lengthways toward the build
	local pile = CFrame.lookAt(pileAt, pileAt + toward)
	if assetAt("CleanACat_Prop_Planks", pile, site) == nil then
		for i = 0, 2 do
			prop(
				"PH_Planks",
				Vector3.new(0.6, 0.15, 2.4),
				WOOD,
				pile * CFrame.new(0, 0.08 + i * 0.16, 0) * CFrame.Angles(0, (i - 1) * 0.08, 0),
				site
			)
		end
	end
	if empty then
		-- posts at the four corners and beams across the top, a little in from the box's edges
		local floor = center.Y - size.Y / 2
		local hx, hz = size.X / 2 - 0.2, size.Z / 2 - 0.2
		local high = math.min(size.Y, 3.4)
		local f = BuilderRounds.FRAME
		for _, c in
			{ Vector2.new(-1, -1), Vector2.new(1, -1), Vector2.new(-1, 1), Vector2.new(1, 1) }
		do
			prop(
				"PH_Frame",
				Vector3.new(f, high, f),
				WOOD,
				CFrame.new(center.X + c.X * hx, floor + high / 2, center.Z + c.Y * hz),
				site
			)
		end
		for _, side in { -1, 1 } do
			prop(
				"PH_Frame",
				Vector3.new(hx * 2 + f, f, f),
				WOOD,
				CFrame.new(center.X, floor + high, center.Z + side * hz),
				site
			)
			prop(
				"PH_Frame",
				Vector3.new(f, f, hz * 2 + f),
				WOOD,
				CFrame.new(center.X + side * hx, floor + high, center.Z),
				site
			)
			prop(
				"PH_Frame",
				Vector3.new(hx * 2 + f, f, f),
				WOOD,
				CFrame.new(center.X, floor + high * 0.45, center.Z + side * hz),
				site
			)
		end
	end
	return site
end

-- (buildSite) A saw and a paint brush in the copy's Hammer, at its Grip, hidden: each tool's parts with their own
-- Transparency. The Hammer is CustomerMotion's joint, so what is in it swings with the hand.
local function makeTools(copy: Model): { [string]: { [BasePart]: number } }?
	local hammer = copy:FindFirstChild("Hammer")
	if hammer == nil or not hammer:IsA("Model") then
		return nil
	end
	local tools: { [string]: { [BasePart]: number } } = { hammer = {}, saw = {}, paint = {} }
	for _, part in partsOf(hammer :: Model) do
		tools.hammer[part] = part.Transparency
	end
	local grip = hammer:FindFirstChild("Grip", true)
	local at = if grip and grip:IsA("Attachment")
		then (grip :: Attachment).WorldCFrame
		else (hammer :: Model):GetPivot()
	local function add(kind: string, asset: string, parts: { { any } })
		local made = assetAt(asset, at, hammer)
		if made then
			made:PivotTo(at) -- held by its own pivot at the grip
			-- Model-Agent's tools (PR 1908) carry a Grip attachment where the hand holds them: put that in the hand
			local grip = made:FindFirstChild("Grip", true)
			if grip and grip:IsA("Attachment") then
				made:PivotTo(at * (grip :: Attachment).WorldCFrame:ToObjectSpace(made:GetPivot()))
			end
			for _, part in partsOf(made) do
				tools[kind][part] = part.Transparency
				part.Transparency = 1
			end
			return
		end
		for _, spec in parts do
			local part = prop(`PH_{kind}`, spec[1], spec[2], at * spec[3], hammer)
			tools[kind][part] = 0
			part.Transparency = 1
		end
	end
	add("saw", "CleanACat_Prop_Saw", {
		{ Vector3.new(0.14, 0.3, 0.3), Color3.fromRGB(200, 70, 60), CFrame.new(0, 0, -0.1) },
		{ Vector3.new(0.04, 0.34, 1.1), Color3.fromRGB(205, 210, 215), CFrame.new(0, -0.08, -0.8) },
	})
	add("paint", "CleanACat_Prop_PaintBrush", {
		{ Vector3.new(0.09, 0.09, 0.6), WOOD, CFrame.new(0, 0, -0.3) },
		{ Vector3.new(0.2, 0.08, 0.12), Color3.fromRGB(190, 190, 195), CFrame.new(0, 0, -0.64) },
		{ Vector3.new(0.2, 0.09, 0.22), Color3.fromRGB(120, 200, 230), CFrame.new(0, 0, -0.8) },
	})
	return tools
end

-- (buildSite) Shows the tool for `kind` and hides the rest.
local function holdTool(r: Round, kind: string)
	local tools = r.tools
	if tools == nil then
		return
	end
	for name, parts in tools do
		for part, own in parts do
			part.Transparency = if name == kind then own else 1
		end
	end
	r.copy:SetAttribute(BuilderRounds.TOOL_ATTRIBUTE, kind)
end

-- Starts a round for `real`. True when no round began but one may at the next look (builderOne: his parts are not
-- here yet); otherwise a builder left without a round is not looked at again until the builds change.
local function begin(real: Model, item: string?): boolean
	local folder = real.Parent
	if folder == nil then
		return false
	end
	local key = item or ""
	farFrom[key] = nil
	local center, size, site = target(folder, item)
	if center == nil or size == nil then
		return false
	end
	local one = oneOn()
	local camera = Workspace.CurrentCamera
	if camera and (camera.CFrame.Position - center).Magnitude > BuilderRounds.RANGE then
		if one then
			farFrom[key] = center -- (builderOne) looked at again once the player is back in range
		end
		return false
	end
	if one and #partsOf(real) == 0 then
		return true -- (builderOne) his Model is here before his parts: a copy made now would be empty
	end
	-- (builderAway) a copy on its way home turns round and comes back; it starts from where it is
	-- ((builderTwo) the one nearest this build)
	local taken = BuilderPuff.take(if most() > 1 then center else nil)
	local copy = taken or copyOf(real)
	if copy == nil then
		return false
	end
	local pivot = if taken then taken:GetPivot() else real:GetPivot()
	local box, boxSize = real:GetBoundingBox()
	local lift = real:GetPivot().Position.Y - (box.Position.Y - boxSize.Y / 2)
	local saved: { [BasePart]: number } = {}
	if one then
		veil(real) -- (builderOne) hidden by the veil, which also hides parts of his that arrive later
	else
		for _, p in partsOf(real) do
			saved[p] = p.Transparency
			p.Transparency = 1
		end
	end
	if copy.Parent ~= folderOut() then
		copy.Parent = folderOut()
	end
	local around = BuilderRounds.spots(center, size, pivot.Position)
	local onGround = groundOn()
	if onGround then
		around = grounded(around, { real, copy, site })
	end
	local r: Round = {
		real = real,
		copy = copy,
		saved = saved,
		spots = walled(around, { real, copy, site }),
		center = center,
		index = 1,
		from = pivot.Position,
		legAt = os.clock(),
		walk = 0,
		lift = lift,
		item = item,
	}
	if taken == nil and #rounds > 0 then
		-- (builderTwo) a second builder sets off a step along his own way, not out of the first one's body: any
		-- point of that way is one he walks through anyway, so he never starts inside a wall
		local way = r.spots[1] + Vector3.new(0, lift, 0) - r.from
		if way.Magnitude > BuilderRounds.AHEAD * 2 then
			r.from += way.Unit * BuilderRounds.AHEAD
			copy:PivotTo(CFrame.new(r.from) * pivot.Rotation)
		end
	end
	table.insert(rounds, r)
	r.walk = BuilderRounds.walkSeconds((r.spots[1] - (r.from - Vector3.new(0, lift, 0))).Magnitude)
	if kitOn() then
		local folder2 = real.Parent
		local box = if folder2 then folder2:FindFirstChild(BuilderRounds.TOOLBOX) else nil
		if box and box:IsA("Model") then
			local kit = copyOf(box :: Model)
			if kit then
				kit.Name = "Kit"
				local boxCf, boxSize = kit:GetBoundingBox()
				local below = kit:GetPivot().Position.Y - (boxCf.Position.Y - boxSize.Y / 2)
				local kitPos, kitFace = BuilderRounds.kitAt(r.spots[1], center)
				kit:PivotTo(CFrame.lookAt(kitPos, kitPos + kitFace) * CFrame.new(0, below, 0))
				kit.Parent = copy.Parent
				r.kit = kit
			end
		end
	end
	if siteOn() then
		-- (builderGround) a build over something (a jug over its tub) is not an empty spot: no frame of posts
		local empty = site == nil
		if empty and onGround then
			local ground = BuilderRounds.groundAt(center, { real, copy })
			empty = ground == nil or center.Y - size.Y / 2 - ground <= BuilderRounds.FRAME_OVER
		end
		local props = makeSite(center, size, r.spots[1], empty)
		props.Parent = copy.Parent
		r.site = props
		r.tools = makeTools(copy)
		holdTool(r, BuilderRounds.task(1))
	end
	return false
end

local function step(r: Round)
	if r.copy.Parent == nil then
		stop(r)
		return
	end
	-- a real builder that has gone mid-round is looked at by check: a redraw brings a new one (adopted), else it ends
	local now = os.clock()
	local t = now - r.legAt
	if t >= legSeconds(r.walk) then
		-- on to the next spot round the build
		local here = r.spots[r.index]
		r.index = r.index % #r.spots + 1
		r.from = here + Vector3.new(0, r.lift, 0)
		r.legAt = now
		r.walk = BuilderRounds.walkSeconds((r.spots[r.index] - here).Magnitude)
		t = 0
		holdTool(r, BuilderRounds.task(r.index))
	end
	local along, building = BuilderRounds.leg(t, r.walk)
	local goal = r.spots[r.index] + Vector3.new(0, r.lift, 0)
	local at = r.from:Lerp(goal, along)
	-- he faces the way he walks, and the build while he works
	local look = if along < 1 then goal else Vector3.new(r.center.X, at.Y, r.center.Z)
	local flat = Vector3.new(look.X - at.X, 0, look.Z - at.Z)
	local cf = if flat.Magnitude > 0.05
		then CFrame.lookAt(at, at + flat.Unit)
		else CFrame.new(at) * r.copy:GetPivot().Rotation
	r.copy:PivotTo(cf)
	if (r.copy:GetAttribute("Building") == true) ~= building then
		r.copy:SetAttribute("Building", building)
	end
end

function BuilderRounds.start(isOn: () -> boolean)
	local Shared = ReplicatedStorage:WaitForChild("Shared")
	local Remotes = require(Shared:WaitForChild("Remotes")) :: any
	local SpaLayout = require(Shared:WaitForChild("SpaLayout")) :: any
	local Effects = require(script.Parent) :: any
	local LiveFlags = require(Shared:WaitForChild("LiveFlags")) :: any
	siteOn = function()
		return LiveFlags.isOn(BuilderRounds.SITE_FLAG) == true
	end
	kitOn = function()
		return LiveFlags.isOn(BuilderRounds.KIT_FLAG) == true
	end
	groundOn = function()
		return LiveFlags.isOn(BuilderRounds.GROUND_FLAG) == true
	end
	fitOn = function()
		return LiveFlags.isOn(BuilderRounds.FIT_FLAG) == true
	end
	oneOn = function()
		return LiveFlags.isOn(BuilderRounds.ONE_FLAG) == true
	end
	-- (builderTwo) two builders only with everything a second one leans on: the veil that hides the plot's own
	-- (builderOne), copies that walk home (builderAway) and rounds that belong to their build (builderMove)
	local Passes = require(Shared:WaitForChild("Passes")) :: any
	most = function(): number
		local on = LiveFlags.isOn(BuilderRounds.TWO_FLAG) == true
			and oneOn()
			and BuilderPuff.on()
			and LiveFlags.isOn(BuilderRounds.MOVE_FLAG) == true
		local pass = Players.LocalPlayer:GetAttribute(Passes.ATTRIBUTE_PREFIX .. BuilderRounds.PASS)
			== true
		return BuilderRounds.builders(on, pass)
	end
	BuilderPuff.setMost(most)
	-- (builderKit) the real builder marked idle on this device: he has a build but no place to work it
	local idled: Model? = nil
	local function idle(real: Model?)
		if idled == real then
			return
		end
		if idled and idled.Parent then
			idled:SetAttribute(BuilderRounds.IDLE_ATTRIBUTE, nil)
		end
		idled = real
		if real then
			real:SetAttribute(BuilderRounds.IDLE_ATTRIBUTE, true)
		end
	end
	-- (builderKit) the board's toolbox, hidden on this device whenever the real builder is
	local hiddenBox: Model? = nil
	local function showBox(box: Model?, hide: boolean)
		if hiddenBox and (hiddenBox ~= box or not hide) then
			for _, p in partsOf(hiddenBox :: Model) do
				p.LocalTransparencyModifier = 0
			end
			hiddenBox = nil
		end
		if box and hide and hiddenBox ~= box then
			for _, p in partsOf(box) do
				p.LocalTransparencyModifier = 1
			end
			hiddenBox = box
		end
	end
	local function kitLook()
		if hiddenBox == nil and not kitOn() then
			return -- switch off: no work
		end
		local slot = SpaLayout.slotOf(Players.LocalPlayer)
		local plot = if slot then SpaLayout.plotModel(slot) else nil
		local folder = if plot then plot:FindFirstChild(SpaLayout.STATIONS_FOLDER) else nil
		local found = if folder then folder:FindFirstChild(BuilderRounds.TOOLBOX) else nil
		local box = if found and found:IsA("Model") then found :: Model else nil
		if not kitOn() or box == nil then
			showBox(nil, false)
			return
		end
		local real = folder and folder:FindFirstChild(BuilderRounds.NAME)
		local r = rounds[1]
		-- (builderOne) the toolbox is hidden whenever the builder is: also in the moment before a new one is adopted
		local away = if oneOn()
			then BuilderRounds.realHidden(r ~= nil, lent, BuilderPuff.leaving() ~= nil)
			else r ~= nil and r.real == real
		local hide = BuilderRounds.kitHidden(
			real ~= nil,
			away,
			BuilderPuff.on() and real ~= nil and real:GetAttribute("Building") ~= true
		)
		showBox(box, hide)
	end

	-- (builderOne) One builder is seen: the plot's own is hidden while a copy of him is out, and a copy nobody owns
	-- goes. Looked at every KIT_EVERY seconds and after every check (one runs whenever a builder appears).
	local function oneLook()
		local r = rounds[1] -- only a round begun without builderOne hides the builder itself, and that is one round
		if not oneOn() then
			if veiledReal ~= nil then
				if r and veiledReal == r.real then
					-- the switch went off mid-round: the round keeps him hidden the old way
					for part, own in veiled do
						r.saved[part] = own
					end
					table.clear(veiled)
				end
				unveil()
			end
			return
		end
		if r and next(r.saved) ~= nil then
			-- the switch came on mid-round: the veil takes over what the round hid
			unveil()
			veiledReal = r.real
			for part, was in r.saved do
				veiled[part] = was
			end
			table.clear(r.saved)
		end
		local walking = BuilderPuff.leaving()
		local fx = Workspace:FindFirstChild(FOLDER)
		if fx then
			local held: Instance? = if lent then lentCopy else nil
			for _, child in fx:GetChildren() do
				if
					child.Name == BuilderRounds.NAME
					and child:IsA("Model")
					and child ~= held
					and not BuilderPuff.isLeaving(child)
				then
					local working = false
					for _, each in rounds do
						working = working or (each.copy :: Instance) == child
					end
					if not working then
						child:Destroy() -- a copy nobody owns: it would stand there for good
					end
				end
			end
		end
		local slot = SpaLayout.slotOf(Players.LocalPlayer)
		local plot = if slot then SpaLayout.plotModel(slot) else nil
		local folder = if plot then plot:FindFirstChild(SpaLayout.STATIONS_FOLDER) else nil
		local found = if folder then folder:FindFirstChild(BuilderRounds.NAME) else nil
		if
			found
			and found:IsA("Model")
			and BuilderRounds.realHidden(r ~= nil, lent, walking ~= nil)
		then
			veil(found :: Model)
		elseif veiledReal ~= nil then
			unveil()
		end
	end

	local function check()
		local slot = SpaLayout.slotOf(Players.LocalPlayer)
		local plot = if slot then SpaLayout.plotModel(slot) else nil
		local folder = if plot then plot:FindFirstChild(SpaLayout.STATIONS_FOLDER) else nil
		local real = if folder then folder:FindFirstChild(BuilderRounds.NAME) else nil
		if lent and oneOn() then
			-- (builderOne) a finish scene that never gave the copy back: the copy walks home and rounds go on
			local copy = lentCopy
			local here = copy ~= nil and copy.Parent ~= nil
			if BuilderRounds.lentOver(here, os.clock() - lentAt) then
				lent = false
				lentCopy = nil
				if copy and here then
					BuilderPuff.hand(copy)
				end
			end
		end
		local want = isOn()
			and not Effects.reducedMotion()
			and real ~= nil
			and real:IsA("Model")
			and real:GetAttribute("Building") == true
		-- the builds that get a builder: the one build as before, or (builderTwo) each running one, at most two
		local count = most()
		local first = BuilderRounds.itemOf(running)
		local wanted: { string } = if count > 1 then BuilderRounds.itemsOf(running, count) else {}
		if #wanted == 0 then
			wanted = { first or "" }
		end
		local moves = LiveFlags.isOn(BuilderRounds.MOVE_FLAG) == true
		for index = #rounds, 1, -1 do
			local r = rounds[index]
			-- (builderMove) his build changed under him: this round ends, the next starts at the new build.
			-- (builderTwo) a round belongs to its build; one round too many (the switch or the pass went) ends too
			local moved = want
				and (
					index > count
					or (
						if count > 1
							then table.find(wanted, r.item or "") == nil
							else moves and r.item ~= first
					)
				)
			if moved then
				if BuilderPuff.on() then
					finish(r)
				else
					stop(r)
				end
			elseif want and r.real ~= real and BuilderPuff.on() then
				adopt(r, real :: Model)
			elseif not want or r.real ~= real then
				-- his build ended (or he is gone): with builderAway he walks home; switch off or Reduced Motion: he goes
				if isOn() and not Effects.reducedMotion() then
					finish(r)
				else
					stop(r)
				end
			end
		end
		for key, away in farFrom do
			if gaveUp[key] == real and real ~= nil then
				-- (builderOne) the build was out of range when its round should have started: the player is back
				local camera = Workspace.CurrentCamera
				if camera and not BuilderRounds.far((camera.CFrame.Position - away).Magnitude) then
					gaveUp[key] = nil
					farFrom[key] = nil
				end
			end
		end
		local gaveUpAll = true
		for _, key in wanted do
			local has = false
			for _, r in rounds do
				has = has or (r.item or "") == key
			end
			if
				want
				and not has
				and gaveUp[key] ~= real
				and #rounds + (if lent then 1 else 0) < count
			then
				local before = #rounds
				local again = begin(real :: Model, if key ~= "" then key else nil)
				if #rounds == before and not again then
					gaveUp[key] = real :: Model
				end
			end
			gaveUpAll = gaveUpAll and gaveUp[key] == real
		end
		-- (builderKit) a build he found no place for: he stands still by the board, no hammer at nothing
		local stuck = kitOn()
			and want
			and #rounds == 0
			and gaveUpAll
			and not lent
			and (real :: Model):GetAttribute("Building") == true
		idle(if stuck then real :: Model else nil)
		oneLook() -- (builderOne) a round that began, ended or changed its builder shows at once
	end

	Remotes.event("Builds").OnClientEvent:Connect(function(rawBuilds: unknown)
		table.clear(running)
		table.clear(gaveUp)
		table.clear(farFrom)
		if type(rawBuilds) == "table" then
			for key, build in rawBuilds :: { [any]: any } do
				if type(key) == "string" and type(build) == "table" then
					running[key] = build
				end
			end
		end
		task.defer(check)
	end)
	-- the builder is redrawn on every refresh: look again whenever one appears under any plot
	Workspace.DescendantAdded:Connect(function(d: Instance)
		if d.Name == BuilderRounds.NAME and d:IsA("Model") then
			task.defer(check)
		end
	end)
	-- (washNoSite) the folder hidden on this device while the wash view is up, looked at every frame so a part made
	-- meanwhile or a fade from BuilderPuff never shows
	local cleared = false
	local function clearLook()
		local want = LiveFlags.isOn(BuilderRounds.CLEAR_FLAG) == true and inWash()
		if not want and not cleared then
			return
		end
		cleared = want
		local folder = Workspace:FindFirstChild(FOLDER)
		if folder == nil then
			return
		end
		local modifier = if want then 1 else 0
		for _, d in folder:GetDescendants() do
			if d:IsA("BasePart") then
				local part = d :: BasePart
				if part.LocalTransparencyModifier ~= modifier then
					part.LocalTransparencyModifier = modifier
				end
			end
		end
	end

	local looked = 0
	local kitLooked = 0
	RunService.PreRender:Connect(function()
		local now = os.clock()
		if now - looked >= 1 then
			looked = now
			check()
		end
		if now - kitLooked >= BuilderRounds.KIT_EVERY then
			kitLooked = now
			kitLook()
			oneLook()
		end
		for index = #rounds, 1, -1 do
			step(rounds[index])
		end
		clearLook() -- after step: BuilderPuff's fade sets the same modifier
	end)
end

return BuilderRounds
